import localUnitTest from './LocalUnit.test';
import studioLogicTest from './StudioLogic.test';

export default function testsuite() {
  localUnitTest();
  studioLogicTest();
}
