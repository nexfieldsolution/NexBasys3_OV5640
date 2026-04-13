# NexBasys3_OV5640

## 1. 시험내용
- **Basys3 + OV5640 Preview OK**: OV5640 카메라 센서를 Basys3 보드에 연결하여 정상 동작 확인.
- **PMOD VGA 출력**: 카메라에서 획득한 영상을 PMOD VGA 포트를 통해 모니터에 실시간 출력.

## 2. 시험결과 및 한계
- **Frame Buffer 할당**: Basys3 보드는 외부 램(SDRAM/DDR)이 장착되어 있지 않아, Artix-7 (XC7A35T) 내부의 **BRAM**에 카메라용 프레임 버퍼를 할당함.
- **해상도 제한**: BRAM 용량 한계로 인해 출력 해상도가 **160x120**으로 제한됨.
- **향후 과제**: 더 높은 고해상도를 지원하기 위해서는 외부 램(DDR3 등)을 갖춘 보드로의 마이그레이션이 필수적임.

## 3. 관련 사진 및 스냅샷

### 보드 연결 사진 (Basys3 + OV5640)
![Basys3 Board Connection](./basys3+ov5640.png)

### 카메라 획득 영상 스냅샷 (160x120)
![OV5640 Output Snapshot](./basys3+ov5640-snapshot.png)
