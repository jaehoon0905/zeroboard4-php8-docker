# Zeroboard4 (PHP 8) Docker 실행 환경

이 저장소는 **Zeroboard4(제로보드4)**를 PHP 8 + Apache 환경에서 빠르게 실행할 수 있도록 구성된 Docker 설정입니다.

- Web: `php:8.0.7-apache` 기반 이미지에서 Zeroboard4 소스를 **이미지 빌드 시점에 Git Clone**
- DB: `mariadb:10.4.19`
- 영속 볼륨: 업로드/아이콘/DB 데이터는 Docker Volume로 보존

> 참고: 소스코드는 호스트에 마운트하지 않고(=로컬 폴더에 코드가 없음), 컨테이너 이미지 내부에 포함됩니다.

---

## 1) 요구사항

- Docker
- Docker Compose (또는 `docker compose` 플러그인)

---

## 2) 빠른 시작

이 폴더에서 아래 명령을 실행합니다.

```bash
docker compose up -d --build
```

정상 기동 후 브라우저에서 접속:

- http://localhost/

컨테이너 상태 확인:

```bash
docker compose ps
```

로그 확인:

```bash
docker compose logs -f
```

중지/삭제(볼륨은 유지):

```bash
docker compose down
```

---

## 3) 구성(서비스/볼륨)

### 서비스

- `web`
  - 컨테이너 이름: `zb4_web`
  - 포트: `80:80`
  - 이미지 빌드 시, Zeroboard4 소스를 `https://github.com/zeroboard4/zeroboard4-php8` 에서 clone
  - PHP 설정(빌드 시 주입):
    - `short_open_tag=On`
    - `display_errors=On`
    - `error_reporting=E_ALL & ~E_NOTICE & ~E_DEPRECATED & ~E_WARNING`
    - `date.timezone=Asia/Seoul`
    - `upload_max_filesize=20M`, `post_max_size=20M`

- `db`
  - 컨테이너 이름: `zb4_db`
  - 이미지: `mariadb:10.4.19`
  - 문자셋: `utf8mb4`/`utf8mb4_unicode_ci`

### 영속 볼륨

- `zb_data` → `/var/www/html/data`
- `zb_icon` → `/var/www/html/icon`
- `db_data` → `/var/lib/mysql`

즉, 컨테이너를 내렸다 올려도(`down`/`up`) 아래 데이터는 유지됩니다.

- Zeroboard4의 업로드 데이터(`data`)
- 아이콘(`icon`)
- DB 데이터

### 호스트에서 볼륨 내용 확인(CLI)

볼륨 목록 보기:

```bash
docker volume ls
```

특정 볼륨의 실제 저장 경로(Mountpoint) 확인:

```bash
docker volume inspect zb_data
docker volume inspect zb_icon
docker volume inspect db_data
```

리눅스 호스트에서 `Mountpoint`로 직접 들어가 내용 보기(권한 때문에 `sudo`가 필요할 수 있음):

```bash
sudo ls -al "$(docker volume inspect -f '{{ .Mountpoint }}' zb_data)"
sudo ls -al "$(docker volume inspect -f '{{ .Mountpoint }}' zb_icon)"
sudo ls -al "$(docker volume inspect -f '{{ .Mountpoint }}' db_data)"
```

호스트 경로를 직접 만지는 대신(권장), 임시 컨테이너로 안전하게 확인:

```bash
docker run --rm -it -v zb_data:/vol alpine sh
# 컨테이너 안에서: ls -al /vol
```

```bash
docker run --rm -it -v db_data:/var/lib/mysql alpine sh
# 컨테이너 안에서: ls -al /var/lib/mysql
```

---

## 4) DB 접속 정보(기본값)

`docker-compose.yml` 기본 설정은 아래와 같습니다.

- Host(컨테이너 내부에서): `db`
- Database: `zeroboard`
- User: `zeroboard`
- Password: `zbpassword`
- Root Password: `rootpassword`

> 운영 환경에서는 반드시 비밀번호를 변경하세요.

---

## 5) 비밀번호/포트 변경 방법

### 5-1) DB 비밀번호 변경

[docker-compose.yml](docker-compose.yml)에서 `db.environment` 값을 수정합니다.

예:

```yaml
environment:
  MYSQL_ROOT_PASSWORD: "변경할값"
  MYSQL_DATABASE: zeroboard
  MYSQL_USER: zeroboard
  MYSQL_PASSWORD: "변경할값"
```

변경 후 재기동:

```bash
docker compose up -d --build
```

주의:
- 이미 DB 볼륨(`db_data`)이 생성된 상태에서 비밀번호만 바꾸면, **기존 DB에는 반영되지 않을 수 있습니다.**
- 깨끗하게 다시 시작하려면 (데이터 삭제됨) 아래 “볼륨 초기화”를 참고하세요.

### 5-2) 웹 포트 변경

[docker-compose.yml](docker-compose.yml)에서 `web.ports`를 변경합니다.

예: 8080으로 변경

```yaml
ports:
  - "8080:80"
```

그 다음 접속:

- http://localhost:8080/

---

## 6) 볼륨 초기화(주의: 데이터 삭제)

모든 컨테이너/네트워크/볼륨까지 삭제(=DB/업로드 데이터 전부 삭제)하려면:

```bash
docker compose down -v
```

---

## 7) 컨테이너 내부 접속(디버깅)

웹 컨테이너 쉘 접속:

```bash
docker exec -it zb4_web bash
```

DB 컨테이너 접속:

```bash
docker exec -it zb4_db bash
```

DB 로그인(예):

```bash
mysql -u zeroboard -p zeroboard -h 127.0.0.1
```

---

## 8) 자주 묻는 질문(FAQ)

### Q. 로컬에 소스코드가 보이지 않아요.

A. 이 구성은 소스코드를 호스트에 마운트하지 않고, **이미지 빌드 시점에 Git Clone**하여 컨테이너 이미지 내부에 포함합니다. 
개발 중 코드 수정이 필요하다면, `volumes:`로 소스코드를 바인드 마운트하는 방식으로 구성을 바꿔야 합니다.

### Q. 업로드/DB는 어디에 저장되나요?

A. `zb_data`, `zb_icon`, `db_data` Docker 볼륨에 저장됩니다. 컨테이너를 삭제해도(`down`) 볼륨을 지우지 않으면 데이터는 유지됩니다.

---

## 9) 라이선스/저작권

Zeroboard4 프로젝트의 라이선스 및 저작권은 원본 프로젝트를 따릅니다.
- 소스: https://github.com/zeroboard4/zeroboard4-php8
