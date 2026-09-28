# 이클립스에 올리는 방법

## 1. 프로젝트 만들기

이클립스에서 **File → New → Dynamic Web Project**

| 항목 | 값 |
|---|---|
| Project name | `careshare` |
| Target runtime | **Apache Tomcat v10.1** (없으면 New Runtime 으로 먼저 등록) |
| Dynamic web module version | 6.0 |
| Configuration | Default Configuration for Apache Tomcat v10.1 |

다음(Next)을 두 번 누른 뒤 **Generate web.xml deployment descriptor 를 체크**하고 Finish 를 누릅니다.

## 2. 파일 넣기

압축을 풀면 `careshare` 폴더 안에 `src` 와 `webapp` 이 있습니다.

| 압축 안 | 이클립스 프로젝트 안 |
|---|---|
| `src/careshare` 폴더째 | `src/main/java/` 아래 |
| `webapp` 안의 것 전부 | `src/main/webapp/` 아래 (예전 이클립스는 `WebContent/` 아래) |

`webapp` 폴더 자체가 아니라 **그 안에 있는 것들**(`index.jsp`, `css`, `inc`, `care`, `share` …)을 넣습니다.

넣은 뒤 프로젝트에서 **F5**(새로 고침)를 누릅니다.

## 3. jar 두 개 넣기

`src/main/webapp/WEB-INF/lib/` 안에 넣습니다.

1. **mysql-connector-j-8.x.x.jar** — MySQL 접속용
   https://dev.mysql.com/downloads/connector/j/ 에서 Platform Independent 로 받습니다.
2. **cos-jakarta.jar** — 파일 올리기용

   기존 `cos.jar` 는 javax 기반이라 톰캣 10 에서 동작하지 않습니다.
   **`cos.jar` 와 같이 넣으면 안 됩니다.** 두 jar 에 같은 이름의 클래스가 37개 있어 충돌합니다.

## 4. 실행

프로젝트에서 마우스 오른쪽 → **Run As → Run on Server** → Tomcat v10.1 선택 → Finish

주소창에 `http://localhost:8080/careshare/` 가 뜨면 성공입니다.

---

# 지금 무엇까지 되는가

## DB 없이도 되는 것

**화면 26개가 전부 그대로 보입니다.** 목록과 표에 보기용 줄을 남겨 두었기 때문입니다.
메뉴를 눌러 화면 사이를 돌아다니는 것도 됩니다. 발표 자료용 화면 캡처도 지금 바로 할 수 있습니다.

## DB 를 붙여야 되는 것

아래는 아직 **눌러도 아무 일이 일어나지 않거나 404 가 납니다.** 정상입니다.

- 로그인, 회원가입 → `member/loginProc.jsp` 등 처리 파일이 아직 없습니다
- 목록에 보이는 줄은 **보기용으로 손으로 적어 둔 것**입니다. DB 에서 읽어온 것이 아닙니다
- 저장 버튼을 누르면 `...Proc.jsp` 로 가는데 그 파일이 아직 없습니다

각 화면 맨 위의 `/* TODO (담당) */` 주석에 **어떤 Mgr 의 어떤 메서드를 부르면 되는지** 적어 두었습니다.
그 주석을 풀고 Mgr 를 만들면서, 목록의 보기용 줄을 반복문으로 바꾸면 됩니다.

만들어야 할 파일은 `화면목록.md` 에 담당별로 정리해 두었습니다.

## DB 접속 정보 고치기

`src/careshare/common/DBConnectionMgr.java` 맨 위 여섯 줄만 각자 환경에 맞게 고칩니다.

```java
private static final String DB_NAME  = "careshare";
private static final String DB_HOST  = "localhost";
private static final String DB_PORT  = "3306";
private static final String DB_USER  = "root";
private static final String DB_PASS  = "1234";
```

강사님이 DB 를 따로 열어 주시면 그 이름과 계정으로 바꿉니다.
`serverTimezone=Asia/Seoul` 은 지우지 마세요. 없으면 시간이 UTC 로 들어가서
반납일과 연체 판정이 하루씩 어긋납니다.

---

# 확인해 둔 것

이 묶음을 내보내기 전에 아래를 실제로 돌려서 확인했습니다.

| 확인한 것 | 결과 |
|---|---|
| 자바 소스 30개 컴파일 | 오류 0 · 경고 0 |
| JSP 30개를 톰캣과 같은 방식으로 펼쳐서 컴파일 | 오류 0 |
| `include` 로 생기는 변수 중복 선언 | 18곳 발견 → 전부 고침 |
| 화면 사이 링크 151개 | 잘못된 경로 3곳 발견 → 고침 |
| 모든 화면에 top/bottom include 가 하나씩 있는지 | 30개 전부 통과 |
| 경로에 프로젝트명이 박힌 곳 | 없음 |

**변수 중복 선언이 가장 큰 문제였습니다.** `<%@ include %>` 는 파일을 그 자리에 붙여 넣는 것이라
`top.jsp` 가 선언한 `idKey` 를 화면에서 또 선언하면 톰캣이 컴파일할 때 오류를 냅니다.
18개 화면이 그 상태였고, 그대로 올렸으면 전부 500 오류가 났을 것입니다.

지금은 화면 위쪽에서 `session.getAttribute("idKey")` 를 바로 읽고,
`top.jsp` 아래에서는 `top.jsp` 가 선언한 변수를 그대로 씁니다.

## 아직 확인하지 못한 것

- **실제 톰캣에서 띄워 보지는 못했습니다.** 이 작업 환경에서 톰캣을 받을 수 없었습니다.
  대신 톰캣이 하는 것과 같은 방식(include 펼치기 → 자바로 바꾸기 → 컴파일)으로 검사했습니다.
  문법과 변수 문제는 이걸로 걸러지지만, 실제로 띄웠을 때만 보이는 것이 남아 있을 수 있습니다.
- `table.sql` 을 MySQL 에서 실제로 실행해 보지 못했습니다. HeidiSQL 에서 한 번 돌려 보세요.
