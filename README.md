# PetClinic EKS Platform Evidence

AWS EKS에서 공개 Spring PetClinic을 3-Tier로 배포하고, 확장·네트워크 접근 제어·상태 데이터 장애 조건을 확인한 개인 프로젝트입니다.

> 공개 범위 안내: 이 저장소는 2026-08-03~08-07 베스핀글로벌 클라우드 부트캠프 프로젝트 종료 후, 당시 사용한 `cluster.yaml`, Dockerfile, 배포 순서와 검증 기록을 바탕으로 민감값을 제거해 재구성한 공개 검증본입니다. AWS 계정 ID, 비밀번호, 생성된 리소스 ARN은 포함하지 않습니다. Kubernetes 매니페스트는 공개를 위해 정리한 재구성본이며 원본 파일의 byte-for-byte 보존본이 아닙니다.

## 직접 수행한 범위

- Spring PetClinic 소스 빌드와 multi-stage Docker 이미지 작성
- ECR 이미지 등록, `eksctl` 기반 EKS 클러스터와 노드 그룹 구성
- ALB → Nginx → Spring PetClinic → MySQL → EBS 요청·데이터 경로 구성
- HPA 2→6→2 확장·축소 확인
- NetworkPolicy 적용 및 비인가 Pod의 MySQL 직접 접근 차단 확인
- Node Drain으로 EBS volume node affinity·Multi-Attach 제약 재현
- Pod/StatefulSet 재생성 후 PVC 데이터 영속성 확인

공개 Spring PetClinic을 사용했으며 신규 Spring 비즈니스 기능은 개발하지 않았습니다.

## 아키텍처

![EKS 3-Tier architecture](docs/screenshots/01-architecture.png)

```text
Internet → AWS ALB → Nginx Deployment(2)
                    → App Deployment(2~6, HPA)
                    → MySQL StatefulSet(1) → EBS PVC(20GiB, single AZ)
```

| 영역 | 구성 | 확인한 내용 |
|---|---|---|
| 진입 | AWS Load Balancer Controller, ALB | ALB DNS HTTP 200 |
| Web | Nginx Deployment/Service | App Service로 reverse proxy |
| App | Spring PetClinic Deployment | 2 replicas, HPA 최대 6 |
| Data | MySQL StatefulSet, EBS CSI | PVC Bound, 재생성 뒤 데이터 유지 |
| 접근 제어 | Kubernetes NetworkPolicy | 비인가 Pod→MySQL timeout |

## 저장소 구성

```text
.
├─ Dockerfile                  # 프로젝트에서 사용한 multi-stage 빌드
├─ infra/cluster.yaml          # 프로젝트에서 사용한 eksctl 구성
├─ k8s/                        # 공개용으로 정리한 Kubernetes 매니페스트
├─ scripts/                    # 설치·배포·검증 명령
└─ docs/
   ├─ VALIDATION.md            # 캡처와 판정 기준
   └─ KNOWN_LIMITATIONS.md     # 운영 전환 전 보완점
```

## 배포 흐름

실행 전 AWS CLI, `eksctl`, `kubectl`, Helm이 필요합니다. 계정 정보와 DB 비밀번호는 파일에 저장하지 않고 실행 시 환경 변수로 전달합니다.

```bash
eksctl create cluster -f infra/cluster.yaml
export ALB_POLICY_ARN="arn:aws:iam::<account>:policy/AWSLoadBalancerControllerIAMPolicy"
./scripts/install-addons.sh

export ECR_IMAGE="<account>.dkr.ecr.ap-northeast-2.amazonaws.com/petclinic:<tag>"
export DB_PASSWORD="<runtime-secret>"
./scripts/deploy.sh
./scripts/validate.sh
```

`ALB_POLICY_ARN`은 AWS Load Balancer Controller 공식 IAM 정책을 계정에 생성한 뒤 받은 ARN입니다. 스크립트는 해당 정책을 Kubernetes ServiceAccount에 연결하며, 정책이나 자격 증명을 저장소에 포함하지 않습니다.

## 검증 결과

- ALB DNS에서 Spring PetClinic 화면 응답
- CPU 부하에서 App replica 2→6, 부하 제거 후 2로 축소
- 허용되지 않은 Pod의 MySQL 3306 직접 접근 timeout
- Node Drain 뒤 단일 AZ EBS의 스케줄링·Multi-Attach 제약 확인
- StatefulSet 재생성 뒤 기존 진료 데이터 유지

증거 캡처와 판정 기준은 [docs/VALIDATION.md](docs/VALIDATION.md)에 정리했습니다.

## 한계

이 구성은 고가용성이나 성능을 증명하는 운영 환경이 아닙니다. MySQL 1개와 단일 AZ EBS, HTTP 80, 수동 `kubectl`, 제한적인 관측성으로 구성한 학습 프로젝트입니다. 운영 전환 시 필요한 변경은 [docs/KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md)에 분리했습니다.

## Related project

- [TradePilot — deterministic finance agent](https://github.com/qkrwlgh335-lab/tradepilot-ai-finance-agent)
