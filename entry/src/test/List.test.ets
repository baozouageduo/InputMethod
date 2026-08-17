import localUnitTest from './LocalUnit.test';
import lexiconDataTest from './LexiconData.test';
import pinyinEngineTest from './PinyinEngine.test';
import recognitionProviderTest from './RecognitionProvider.test';
import traditionalConverterTest from './TraditionalConverter.test';

export default function testsuite() {
  localUnitTest();
  lexiconDataTest();
  pinyinEngineTest();
  recognitionProviderTest();
  traditionalConverterTest();
}
