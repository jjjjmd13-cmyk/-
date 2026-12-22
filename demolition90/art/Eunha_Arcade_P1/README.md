# 은하오락실 3D 그래픽 · P1

오락기 13대, 의자 8개, 계산대와 금고, 승합차, 반출품 11종, 1인칭 장갑과 도구를 담았습니다. 기존 게임과 별도로 열어볼 수 있는 Godot 프로젝트와 Blender 편집 원본이 들어 있습니다.

[모델 연결 안내서](Guide_KO.txt) · [개선 제안과 금고 시험 결과](D90_Review_KO.txt) · [미리보기 5장](Preview/)

![계산대와 은하오락실 내부](Preview/01_Counter.jpg)

## 파일 받기

`Eunha_Arcade_P1.zip.001`부터 `.004`까지 4개를 같은 폴더에 받으세요. 이 브랜치를 클론한 경우에는 이 폴더에 이미 들어 있습니다. 네 파일을 순서대로 이어 붙이면 원본 ZIP이 됩니다. 단일 ZIP을 이미 받았다면 바로 압축을 풀면 됩니다.

**Windows**에서 7-Zip을 쓰면 첫 파일 `.001`을 선택해 새 폴더에 풀 수 있습니다. 명령 프롬프트(cmd)에서 직접 합칠 수도 있습니다.

```bat
copy /b Eunha_Arcade_P1.zip.001+Eunha_Arcade_P1.zip.002+Eunha_Arcade_P1.zip.003+Eunha_Arcade_P1.zip.004 Eunha_Arcade_P1.zip
```

**macOS와 Linux**에서는 이 폴더에서 다음 명령을 실행하세요.

```sh
cat Eunha_Arcade_P1.zip.00[1-4] > Eunha_Arcade_P1.zip
unzip Eunha_Arcade_P1.zip -d Eunha_Arcade_P1
```

복원한 ZIP은 42,064,192바이트이며 파일 152개가 들어 있습니다.

```text
SHA-256  07fa43232998874bf4aee77e0798277025c971a7b06472d2722143b0c03db19c
```

## 개발자용 안내

| 용도 | 압축을 푼 폴더 안의 경로 |
| --- | --- |
| Godot에서 조명과 카메라 확인 | `GodotPreview/project.godot`을 가져온 뒤 F5 |
| 텍스처가 들어 있는 전체 장면 | `GodotPreview/EunhaArt/Eunha_Arcade.glb` |
| 게임에 연결할 모델 및 배치 묶음 40개 | `GodotPreview/EunhaArt/Parts/` |
| Blender에서 원본 편집 | `Source/Eunha_Studio.blend` |
| 노드별 위치와 아이템 키 | `Docs/SceneNodes.csv`와 `Docs/Loot.json` |

이 배포 폴더는 `.gdignore`로 기존 게임의 자동 가져오기에서 제외했습니다. 실제 연결 시에는 압축을 푼 `Parts` 폴더 전체를 기존 게임의 `res://EunhaArt/Parts/`로 옮기세요. 기존 `project.godot`와 충돌체, 반출 판정은 그대로 유지합니다. 같은 위치에 전체 장면과 개별 모델을 겹쳐 놓지 마세요.

미리보기는 Blender에서 렌더링했습니다. Godot 4.8 Linux 헤드리스에서 모델과 장면 42개의 로드를 확인했습니다. 기존 게임에 연결한 뒤 Godot 4.3 Windows에서 외관, 충돌, 성능을 확인해야 합니다.

![금고와 차량으로 이어지는 동선](Preview/03_Safe.jpg)

![반출품 11종](Preview/05_Items.jpg)
