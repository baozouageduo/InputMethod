# Third-party notices

The generated offline pinyin index in `entry/src/main/ets/data/LexiconData.ets`
is produced with [pypinyin](https://github.com/mozillazg/python-pinyin),
Copyright (c) 2016 mozillazg, used under the MIT License. The generator pins
the tool version in `tools/requirements.txt`; pypinyin is not included in the
application package and is not required at runtime.

The simplified-to-traditional map in
`entry/src/main/ets/data/TraditionalData.ets` is generated with
[OpenCC](https://github.com/BYVoid/OpenCC) data through
`opencc-python-reimplemented`, used under the Apache License 2.0. The Python
package is a generation-only dependency and is not shipped in the HAP.

