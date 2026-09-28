케어쉐어 — 플랜B 팀 프로젝트
============================

팀원들이 먼저 읽는 문서입니다.


[1] 이클립스에 올리기
──────────────────────────────
  File → Import... → General → Existing Projects into Workspace → Next

  Browse 를 눌러 압축 푼 CareShare 폴더를 고릅니다.
  목록에 careshare 가 뜨면 체크하고,

      ☑ Copy projects into workspace     ← 꼭 체크

  Finish 를 누릅니다.
  체크하면 프로젝트가 워크스페이스(보통 C:\Jsp)로 복사되어
  바탕화면 경로와 상관없어집니다.


[2] 빨간 X 가 뜨면
──────────────────────────────
  거의 항상 톰캣 런타임 이름이 달라서 그렇습니다.

    careshare 우클릭 → Properties → Targeted Runtimes
    → 설치된 Apache Tomcat 체크 → Apply and Close

  목록에 톰캣이 없으면 먼저 등록합니다.
    Window → Preferences → Server → Runtime Environments → Add
    → Apache Tomcat v10.1 → 톰캣 설치 폴더 지정

  그래도 남으면 Properties → Project Facets 에서
  Java 버전을 설치된 JDK 에 맞추고 Project → Clean 을 합니다.


[3] 실행
──────────────────────────────
  careshare 우클릭 → Run As → Run on Server → 톰캣 선택 → Finish

  주소는 톰캣 포트에 따라 둘 중 하나입니다.
    http://localhost/careshare/          (80 포트)
    http://localhost:8080/careshare/     (8080 포트)

  jar 두 개(mysql-connector-j, cos-jakarta)는 이미 넣어 두었습니다.


지금 무엇까지 되나
──────────────────────────────
  DB 를 붙이지 않아도 화면 26개가 전부 보입니다.
  메뉴를 눌러 돌아다니는 것도 됩니다.

  로그인해야 보이는 화면(마이페이지·알림·대화방·매칭 상세·
  기관 대시보드·관리자)을 보려면 아래로 들어갑니다.

    localhost/careshare/member/devLogin.jsp

  보호자 · 돌보미 · 기관 · 관리자 중 하나를 고르면 그 상태가 됩니다.
  ※ 이 파일은 발표 전에 지웁니다. 지금은 화면 확인용입니다.

  저장 버튼 대부분은 아직 404 가 납니다. 처리 파일이 아직 없어서입니다.
  그게 우리가 이제부터 만들 부분입니다.


[4] 이번 주에 할 것
──────────────────────────────
  1. 위 [1]~[3] 으로 프로젝트를 띄워 본다
  2. 본인이 맡은 화면을 직접 눌러 본다 → 화면목록.md
  3. 개발_규격.md 를 읽는다  ← 제일 중요
  4. 견본 코드 두 개를 읽는다
       src/main/java/careshare/common/MemberMgr.java
       src/main/webapp/member/loginProc.jsp

  코드는 아직 쓰지 않습니다. DB 가 확정되면 시작합니다.


[5] 하지 말 것
──────────────────────────────
  ※ DBConnectionMgr.java 를 각자 고치지 마세요.
    DB 이름과 계정이 확정되면 팀장이 한 번에 고쳐 다시 공유합니다.
    각자 고치면 버전이 네 개 생깁니다.

  ※ 공통 파일은 팀장만 고칩니다.
    careshare.css / inc/top.jsp / inc/bottom.jsp / Bean 25개 / DBConnectionMgr
    고칠 일이 생기면 팀장에게 말합니다.
    (실제로 careshare.css 한 줄 때문에 검색창이 깨진 적이 있습니다)

  ※ DB 구조를 바꿔야 하면 먼저 말합니다.
    컬럼 하나를 말없이 추가하면 남의 코드가 깨집니다.


폴더 안내
──────────────────────────────
  careshare/                이클립스 프로젝트 (이것만 Import 하면 됩니다)
    src/main/java           Bean 25개 + Mgr
    src/main/webapp         화면 26개 (JSP 37개) + css + inc
    sql/table.sql           테이블 25개 만드는 스크립트
    test/                   Mgr 검사 프로그램 3개

    개발_규격.md            ★ 제일 먼저 읽을 것
    화면목록.md             누가 어느 파일을 맡는지
    검증결과.md             어디까지 확인했는지
    SETUP_이클립스.md       설치 자세한 설명

  화면모음/                 화면 30장 사진 (모음 4장 + 낱장 30장)
  문서/                     기능설계서 · DB설계서 · 업무분담서
