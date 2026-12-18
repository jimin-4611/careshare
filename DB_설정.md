# DB 설정 — 팀원 전원이 한 번씩 합니다

## 1. 접속 정보

강사님이 열어 주신 서버입니다.

| 항목 | 값 |
|---|---|
| 호스트 | 팀장에게 따로 받습니다 |
| 포트 | 팀장에게 따로 받습니다 |
| 계정 | 팀장에게 따로 받습니다 |
| 비밀번호 | 팀장에게 따로 받습니다 |
| 데이터베이스 | `careshare` |

## 2. 왜 비밀번호를 코드에 적지 않는가

`DBConnectionMgr.java` 에 비밀번호를 적으면 git 에 그대로 올라갑니다.
**강사님 서버의 root 비밀번호**이고, 다른 팀 데이터베이스까지 전부 지울 수 있는 계정입니다.
한 번 커밋되면 나중에 지워도 커밋 기록에 영구히 남습니다.

그래서 이렇게 나눴습니다.

| 파일 | git 에 올라가나 | 하는 일 |
|---|---|---|
| `DBConnectionMgr.java.example` | 올라감 | 본보기. 비밀번호 자리가 비어 있음 |
| `DBConnectionMgr.java` | **안 올라감** | 각자 만들어 쓰는 실제 파일 |

## 3. 팀원이 할 일 (한 번만)

이클립스에서 `src/main/java/careshare/common` 폴더를 엽니다.

1. `DBConnectionMgr.java.example` 를 복사해서 같은 폴더에 붙여넣기
   (파일 우클릭 → Copy → 같은 폴더에서 Paste)
2. 이름을 `DBConnectionMgr.java` 로 바꿉니다
3. 파일을 열어 맨 위의 본보기 안내 주석을 지웁니다 (지우지 않아도 됩니다)
4. `DB_PASS` 에 팀장에게 받은 비밀번호를 적고 저장합니다

확장자가 `.example` 인 이유가 있습니다. `.java` 로 두면 이클립스가
컴파일하려 드는데, 같은 폴더에 `DBConnectionMgr` 클래스가 둘이 되어
"이미 정의된 형식입니다" 오류가 납니다.

```java
private static final String DB_NAME  = "careshare";
private static final String DB_HOST  = "your-db-host";
private static final String DB_PORT  = "3306";
private static final String DB_USER  = "your-db-user";
private static final String DB_PASS  = "여기에 비밀번호";   // ← 이 줄만 고칩니다
```

## 4. 팀장이 할 일 (한 번만)

### 4-1. git 에서 옛 파일을 떼어 냅니다

`DBConnectionMgr.java` 가 이미 git 에 올라가 있으면 `.gitignore` 에 적어도 계속 따라갑니다.
이클립스 터미널이나 명령 프롬프트에서 `C:\Jsp\careshare` 로 가서 한 줄 칩니다.

```
git rm --cached src/main/java/careshare/common/DBConnectionMgr.java
```

`--cached` 는 **git 에서만 빼고 내 컴퓨터의 파일은 그대로 둔다**는 뜻입니다.
파일이 지워지지 않으니 안심하셔도 됩니다.

그 다음 커밋합니다.

```
git add .gitignore src/main/java/careshare/common/DBConnectionMgr.java.example
git commit -m "DB 접속 정보를 git 에서 분리"
git push
```

### 4-2. 테이블을 만듭니다

HeidiSQL 로 위 접속 정보로 붙습니다.

**★ 왼쪽 목록에서 `careshare` 가 선택돼 있는지 반드시 확인하십시오.**
`root` 계정이라 다른 팀 데이터베이스도 전부 보입니다.
다른 팀 것을 선택한 채로 돌리면 그 팀 테이블이 날아갑니다.

```
1) sql/table.sql   테이블 25개 · 외래키 35개
2) sql/tag.sql     상황 태그 19개 · 물품 태그 6개
3) (맨 마지막에) sql/data.sql   시연 데이터
```

`table.sql` 첫 줄에 `CREATE DATABASE IF NOT EXISTS careshare` 가 있으므로
데이터베이스가 없으면 알아서 만들어집니다.

### 4-3. 확인합니다

톰캣을 켜고 이 주소를 엽니다.

```
localhost/careshare/dbcheck.jsp
```

테이블 25개가 전부 ○ 이고 태그 개수가 0 이 아니면 끝난 것입니다.
**이 파일은 발표 전에 지웁니다.**

## 5. 다른 팀과 겹치지 않는가

겹치지 않습니다. 데이터베이스가 팀마다 따로 있습니다.
다른 팀에 `member` 테이블이 있어도 `careshare.member` 와는 아무 상관이 없습니다.

다만 `root` 계정을 함께 쓰므로, SQL 을 돌리기 전에 어느 데이터베이스가
선택돼 있는지 확인하는 습관을 들이십시오.
