import { relationalStore } from "@kit.ArkData";
import { BusinessError } from "@kit.BasicServicesKit";
import { Context } from "@kit.AbilityKit";

// 统一持有加密 RDB 实例，并以初始化 Promise 作为所有异步读写的就绪屏障。
export class DatabaseUtil {
  private static instance: DatabaseUtil;
  private static store: relationalStore.RdbStore | null = null;
  private static initPromise: Promise<void> | null = null;

  public static getInstance(): DatabaseUtil {
    if (DatabaseUtil.instance == null) {
      console.log(`DatabaseUtil is not initialized`);
      DatabaseUtil.instance = new DatabaseUtil();
    }
    return DatabaseUtil.instance;
  }

  public static async init(context: Context): Promise<void> {
    const STORE_CONFIG: relationalStore.StoreConfig = {
      name: "sure2share.sql",
      securityLevel: relationalStore.SecurityLevel.S4,
      encrypt: true
    }
    // 并发初始化复用同一 Promise，避免重复打开数据库；建表在连接就绪后执行。
    if (!DatabaseUtil.initPromise) {
      DatabaseUtil.instance = new DatabaseUtil();
      DatabaseUtil.initPromise = new Promise((resolve, reject) => {
        relationalStore.getRdbStore(context, STORE_CONFIG, (err, store) => {
          if (err) {
            reject(err);
            console.log(`Failed to get RdbStore, message: ${err.message}`);
            return;
          }
          DatabaseUtil.store = store;
          resolve();
        });
      });
    }
    await DatabaseUtil.initPromise;
    await DatabaseUtil.getInstance().createTables();
  }

  // 建表失败仅记录日志，不阻断 Ability 启动；后续仓储操作仍会按数据库错误失败。
  async createTables(): Promise<void> {
    const createHistoryTableSql = `
      CREATE TABLE IF NOT EXISTS history (
        id TEXT PRIMARY KEY,
        content TEXT NOT NULL,
        timestamp INTEGER NOT NULL
      )
    `;
    try {
      await this.executeSql(createHistoryTableSql);
      console.log('History table created successfully');
    } catch (err) {
      const error = err as BusinessError;
      console.log(`Failed to create history table, message: ${error.message}`);
    }
  }

  // 时间戳加随机尾缀用于降低同毫秒写入的主键碰撞概率。
  generateId(): string {
    return `${Date.now()}_${Math.random().toString(36).substring(2, 9)}`;
  }

  // 底层回调统一转换为 Promise；未完成 init 或 store 缺失时禁止静默执行。
  async executeSql(sql: string): Promise<boolean> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.executeSql(sql, (err) => {
          if (err) {
            console.log(`Failed to execute sql: ${sql}, error message: ${err.message}`);
            reject(err);
          } else {
            resolve(true);
          }
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error('Database is undefined'));
      }
    })
  }

  async insertData(table: string, data: relationalStore.ValuesBucket): Promise<number> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.insert(table, data, (err, rowId) => {
          if (err) {
            console.log(`Insert into ${table} failed, message is ${err.message}`);
            reject(err);
            return;
          }
          console.log(`Insert into ${table} successful, rowId = ${rowId}`);
          DatabaseUtil.store?.commit();
          resolve(rowId);
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error('Database is undefined'));
      }
    });
  }

  async updateData(table: string, id: string, data: relationalStore.ValuesBucket): Promise<void> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      let predicates = new relationalStore.RdbPredicates(table);
      predicates.equalTo("id", id);
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.update(data, predicates, (err, rows) => {
          if (err) {
            console.log(`Update ${table} failed, message is ${err.message}`);
            reject(err);
            return;
          }
          console.log(`Updated ${table}, row count: ${rows}`);
          DatabaseUtil.store?.commit();
          resolve();
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error('Database is undefined'));
      }
    })
  }

  async deleteData(table: string, id: string): Promise<void> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      let predicates = new relationalStore.RdbPredicates(table);
      predicates.equalTo("id", id);
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.delete(predicates, (err, rows) => {
          if (err) {
            console.log(`Delete from ${table} failed, message is ${err.message}`);
            reject(err);
            return;
          }
          console.log(`Deleted from ${table}, row count: ${rows}`);
          DatabaseUtil.store?.commit();
          resolve();
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error(`Database is undefined`));
      }
    })

  }

  async deleteAllData(table: string): Promise<void> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      let predicates = new relationalStore.RdbPredicates(table);
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.delete(predicates, (err, rows) => {
          if (err) {
            console.log(`Delete from ${table} failed, message is ${err.message}`);
            reject(err);
            return;
          }
          console.log(`Deleted from ${table}, row count: ${rows}`);
          DatabaseUtil.store?.commit();
          resolve();
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error(`Database is undefined`));
      }
    })
  }

  // 查询结果必须在关闭 ResultSet 前复制为 ValuesBucket，避免游标资源跨层泄漏。
  async queryAllData(table: string): Promise<relationalStore.ValuesBucket[]> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      let result: relationalStore.ValuesBucket[] = [];
      let predicates = new relationalStore.RdbPredicates(table);
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.query(predicates, async (err, resultSet) => {
          if (err) {
            console.log(`Query ${table} failed, message is ${err.message}`);
            reject(err);
            return;
          } else {
            console.log(`Query from ${table}, row count: ${resultSet.rowCount}`);
            while (resultSet.goToNextRow()) {
              result.push(resultSet.getRow());
            }
          }
          resultSet.close();
          resolve(result);
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error('Database is undefined'));
      }
    })
  }

  // 未命中记录时返回空 ValuesBucket，调用方需以字段缺失判断“无结果”。
  async querySingleRow(table: string, id: string): Promise<relationalStore.ValuesBucket> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      let result: relationalStore.ValuesBucket = {};
      let predicates = new relationalStore.RdbPredicates(table);
      predicates.equalTo("id", id);
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.query(predicates, async (err, resultSet) => {
          if (err) {
            console.log(`Query ${table} failed, message is ${err.message}`);
            reject(err);
            return;
          } else {
            console.log(`Query from ${table}, row count: ${resultSet.rowCount}}`);
            if (resultSet.goToNextRow()) {
              result = resultSet.getRow();
            }
          }
          resultSet.close();
          resolve(result);
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error('Database is undefined'));
      }
    })
  }

  querySingleData(table: string, whereColumn: string, whereValue: string,
    needColumn: string): relationalStore.ValueType {
    let result: relationalStore.ValueType = '';
    try {
      let predicates = new relationalStore.RdbPredicates(table);
      predicates.equalTo(whereColumn, whereValue);
      if (DatabaseUtil.store != null) {
        const resultSet = DatabaseUtil.store.querySync(predicates, [needColumn]);
        if (resultSet.goToNextRow()) {
          result = resultSet.getValue(resultSet.getColumnIndex(needColumn));
        }
      } else {
        console.log(`Database is undefined`);
      }
    } catch (err) {
      const error = err as BusinessError;
      console.log(`Query ${table} failed, message is ${error.message}`);
    }
    return result;
  }

  // 空白搜索表示全部记录；所有结果始终按时间倒序，供历史页直接展示。
  async queryHistoryBySearch(searchText: string): Promise<relationalStore.ValuesBucket[]> {
    await DatabaseUtil.initPromise;
    return new Promise((resolve, reject) => {
      let result: relationalStore.ValuesBucket[] = [];
      let predicates = new relationalStore.RdbPredicates('history');
      if (searchText && searchText.trim() !== '') {
        predicates.contains('content', searchText);
      }
      predicates.orderByDesc('timestamp');
      if (DatabaseUtil.store != null) {
        DatabaseUtil.store.query(predicates, async (err, resultSet) => {
          if (err) {
            console.log(`Query history failed, message: ${err.message}`);
            reject(err);
            return;
          } else {
            console.log(`Query from history, row count: ${resultSet.rowCount}`);
            while (resultSet.goToNextRow()) {
              result.push(resultSet.getRow());
            }
          }
          resultSet.close();
          resolve(result);
        })
      } else {
        console.log(`Database is undefined`);
        reject(new Error('Database is undefined'));
      }
    })
  }
}
