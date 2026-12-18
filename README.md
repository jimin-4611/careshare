# 케어쉐어 (CareShare)

부산 지역 **돌봄 매칭**과 **복지용구 공유(대여)** 를 한곳에서 하는 웹 서비스입니다.
플랜B 팀 프로젝트입니다.

- **케어**: 보호자가 요청서를 쓰면 조건에 맞는 돌보미를 점수순으로 추천하고, 대화방을 거쳐 매칭합니다.
- **쉐어**: 기관이 등록한 복지용구를 검색하고 대여를 신청하며, 기관은 신청·반납을 관리합니다.
- **커뮤니티**: 질문·정보 게시판, 답변·댓글, [도움되었어요], 신고를 지원합니다.
- **안내 챗봇**: 사이트 이용 안내서를 검색해 답하는 챗봇입니다. 로컬 Ollama를 씁니다.

## 기술 스택

| 구분 | 내용 |
|---|---|
| 언어 | Java 17 |
| 웹 | JSP / Servlet (Jakarta EE, Dynamic Web Module 6.0) |
| 서버 | Apache Tomcat 10.1 |
| DB | MySQL 8 (`mysql-connector-j 8.0.32`) |
| 파일 업로드 | `cos-jakarta` |
| 챗봇 | Ollama (`qwen2.5:3b`, 임베딩 `bge-m3`) |
| 개발 도구 | Eclipse (Dynamic Web Project) |

jar 두 개는 `src/main/webapp/WEB-INF/lib` 에 이미 들어 있습니다.

## 폴더 구조

```
src/main/java/careshare/
  common/     회원·로그인·알림·검색·관리자·파일·필터 등 공통
  care/       돌보미·요청서·추천·매칭·대화방·구직 공고
  share/      기관·제품·실물(재고)·대여·반납 알림·물품 검색
  community/  게시글·답변·댓글·도움되었어요·신고
  chatbot/    안내 챗봇 (검색 → 답변 생성 → 답변 검사)
src/main/webapp/
  index.jsp, totalSearch.jsp   메인, 통합 검색
  member/ care/ share/ community/ alarm/ mypage/ admin/   화면과 처리(*Proc.jsp)
  inc/        공통 머리·꼬리·챗봇·대화 도크
  css/careshare.css
  WEB-INF/chatbot/   챗봇 설정(chatbot.properties)과 안내서(guide/)
sql/          테이블·기초 데이터·시연 데이터·변경 스크립트
test/         Mgr 검사 프로그램, chatbot/ 챗봇 검색 평가 도구
```

## 시작하기

### 1. 이클립스로 가져오기

1. `File → Import → General → Existing Projects into Workspace`
2. 이 저장소 폴더를 고르고 **Copy projects into workspace** 에 체크한 뒤 Finish
3. 빨간 X가 뜨면 `프로젝트 우클릭 → Properties → Targeted Runtimes` 에서 설치된 Tomcat 10.1에 체크합니다.
   그래도 남으면 Project Facets의 Java 버전을 설치된 JDK에 맞추고 `Project → Clean` 을 합니다.

자세한 설명은 [SETUP_이클립스.md](SETUP_이클립스.md) 를 보세요.

### 2. DB 접속 설정

비밀번호가 든 `DBConnectionMgr.java` 는 git에 올리지 않습니다(`.gitignore` 에 등록됨).

1. `src/main/java/careshare/common/DBConnectionMgr.java.example` 를 같은 폴더에 복사합니다.
2. 이름을 `DBConnectionMgr.java` 로 바꿉니다.
3. `DB_PASS` 에 비밀번호를 적습니다. 비밀번호는 팀장에게 따로 받습니다.

자세한 내용은 [DB_설정.md](DB_설정.md) 에 있습니다.

### 3. DB 만들기

아래 순서대로 실행합니다. 다시 돌려도 됩니다(각 파일이 자기 표를 먼저 비웁니다).

1. `sql/table.sql`: 테이블
2. `sql/tag.sql`: 태그
3. `sql/zipcode.sql`: 부산 우편번호 14,758건. **`data.sql` 보다 먼저** 돌려야 합니다.
4. `sql/data.sql`: 시연 데이터
5. 서버를 띄운 뒤 `/careshare/recalc.jsp` 를 한 번 엽니다. 돌보미 추천 점수를 계산하며 1분쯤 걸립니다.

`sql/` 의 `add_*` · `fix_*` · `change_*` · `site_text_*` 파일은 기존 DB에 덧붙이는 변경 스크립트입니다.
데이터 내용과 계정은 [시연데이터_안내.txt](시연데이터_안내.txt) 를 보세요.

### 4. 실행

`프로젝트 우클릭 → Run As → Run on Server → Tomcat 10.1`

- `http://localhost:8080/careshare/` (80 포트로 띄웠다면 `http://localhost/careshare/`)

### 5. 챗봇 (선택)

Ollama를 켜고 모델 두 개를 받아 둡니다. 설정은 `WEB-INF/chatbot/chatbot.properties` 에 있습니다
(기본 주소 `http://localhost:11434`).

```bash
ollama pull qwen2.5:3b
```

```bash
ollama pull bge-m3
```

Ollama가 꺼져 있어도 나머지 사이트는 그대로 동작합니다.

## 시연 계정

비밀번호는 모두 `1234` 이고, 관리자만 `admin1234` 입니다.

| 아이디 | 역할 |
|---|---|
| `aaa` | 보호자 (요청서 1건) |
| `bbb` | 돌보미 (`aaa` 요청서 추천 1위) |
| `admin` | 관리자 |
| `usr001` ~ `usr300` | 보호자 |
| `cgv001` ~ `cgv500` | 돌보미 |
| `agn01` ~ `agn30` | 기관 |

## 개발 규칙

- 코드를 쓰기 전에 [개발_규격.md](개발_규격.md) 를 읽습니다.
- 공통 파일(`careshare.css`, `inc/top.jsp`, `inc/bottom.jsp`, Bean, `DBConnectionMgr`)과 DB 구조를 바꿀 때는 먼저 팀에 알립니다.
- 작업 브랜치는 `main` 하나입니다.

## 발표 전에 지울 것

확인용 파일이라 공개 시연 전에 지웁니다.

- `member/devLogin.jsp`: 비밀번호 없이 역할을 골라 로그인
- `recalc.jsp`: 추천 점수 재계산
- `dbcheck.jsp`: DB 접속 확인

## 문서

| 문서 | 내용 |
|---|---|
| [개발_규격.md](개발_규격.md) | 코드 작성 규칙 |
| [화면목록.md](화면목록.md) | 화면별 파일과 기능 코드 |
| [DB_설정.md](DB_설정.md) | DB 접속 설정 |
| [SETUP_이클립스.md](SETUP_이클립스.md) | 이클립스·톰캣 설치 |
| [시연데이터_안내.txt](시연데이터_안내.txt) | 시연 데이터와 계정 |
| [검증결과.md](검증결과.md) | 검증한 내용 |
| [이번_변경.md](이번_변경.md) | 변경 기록 |
| [test/README.txt](test/README.txt) | Mgr 검사 프로그램 |
| [test/chatbot/README.txt](test/chatbot/README.txt) | 챗봇 평가 도구 |
