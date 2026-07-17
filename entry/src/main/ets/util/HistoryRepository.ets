import { relationalStore } from '@kit.ArkData';
import { HistoryItem } from '../model/historyModel';
import { DatabaseUtil } from './DatabaseUtil';

const HISTORY_TABLE = 'history';

// 封装 history 表结构，使页面只依赖 HistoryItem 而不接触 RDB ValuesBucket。
export class HistoryRepository {
  private dbUtil: DatabaseUtil = DatabaseUtil.getInstance();

  // 每次成功转换形成一条独立快照，不按内容去重或覆盖旧记录。
  async add(content: string): Promise<number> {
    const item: relationalStore.ValuesBucket = {
      id: this.dbUtil.generateId(),
      content,
      timestamp: Date.now()
    };
    return await this.dbUtil.insertData(HISTORY_TABLE, item);
  }

  // 数据库负责文本检索和排序，仓储层负责把弱类型行映射为领域模型。
  async search(searchText: string): Promise<HistoryItem[]> {
    const results = await this.dbUtil.queryHistoryBySearch(searchText);
    const historyItems: HistoryItem[] = [];
    for (let i = 0; i < results.length; i++) {
      const row = results[i];
      historyItems.push({
        id: row.id as string,
        content: row.content as string,
        timestamp: row.timestamp as number
      });
    }
    return historyItems;
  }

  async delete(id: string): Promise<void> {
    await this.dbUtil.deleteData(HISTORY_TABLE, id);
  }
}
