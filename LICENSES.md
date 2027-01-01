# 함께 들어 있는 남의 프로그램과 조건

캐릭터 스튜디오(`engine.exe`, `updater.exe`, `tracker.exe`, `dvcheck.exe`, `DetectorCamera.dll`)와 스크립트, 글, 그림은 오픈소스가 아닙니다. 개인이 방송에 쓰라고 나눈 것이니 다시 올리거나 팔지 말아 주세요. 잠긴 캐릭터의 조건은 열쇠를 준 사람에게 물어보세요. 아래는 함께 들어 있는 남의 것입니다.

| 이름 | 쓰는 곳 | 조건 | 원문 |
|---|---|---|---|
| Dear ImGui 1.91.9b (Omar Cornut) | 화면의 버튼과 글자 | MIT | 설치 폴더의 `LICENSE-imgui.txt` |
| JSON for Modern C++ 3.11.3 (Niels Lohmann) | 설정 파일 읽기 | MIT | `LICENSE-json.txt` |
| MediaPipe 0.10.32와 Face Landmarker (Google) | 기본 얼굴 추적 | Apache License 2.0 | `mediapipe\LICENSE`, 받은 곳과 해시는 `mediapipe\SOURCES.md` |
| ProggyClean 글꼴 (Tristan Grimmer) | Dear ImGui에 함께 든 글꼴 | MIT | 아래 |
| OpenCV, zlib (MediaPipe 라이브러리 안에 들어 있음) | 기본 얼굴 추적 | Apache License 2.0, zlib License | [OpenCV](https://github.com/opencv/opencv/blob/4.x/LICENSE), [zlib](https://zlib.net/zlib_license.html). MediaPipe가 쓰는 그 밖의 라이브러리는 [MediaPipe 0.10.32의 third_party](https://github.com/google-ai-edge/mediapipe/tree/v0.10.32/third_party)에 있습니다 |
| NVIDIA Maxine AR SDK 0.8.7의 헤더 (NVIDIA) | NVIDIA 얼굴 추적기와 잇는 선언 | MIT | `LICENSE-nvar.txt` |

NVIDIA AR SDK의 설치 파일과 DLL은 들어 있지 않습니다. 쓰려는 사람이 NVIDIA의 공식 페이지에서 받고, 그 약관을 따릅니다. 스팀의 가상 스피커 드라이버도 들어 있지 않습니다. PC에 스팀이 설치해 둔 것을 씁니다.

## ProggyClean

Copyright (c) 2004, 2005 Tristan Grimmer

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
