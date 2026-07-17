import localUnitTest from './LocalUnit.test';
import parseLinkTest from './ParseLink.test';
import platformClassifierTest from './PlatformClassifier.test';

export default function testsuite() {
  localUnitTest();
  parseLinkTest();
  platformClassifierTest();
}
