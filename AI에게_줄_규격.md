# AI에게 코드를 시킬 때 붙일 규격 — 플랜B 팀 공통

바이브 코딩으로 4명이 각자 만들면, 합칠 때 **컬럼명이 다르고 클래스 구조가 다르고 화면 톤이 달라서** 통합에 일주일이 날아간다. 그걸 막는 유일한 방법은 전원이 같은 규격을 AI에게 붙여 주는 것이다.

아래 **A 블록을 매번 복사해서 프롬프트 맨 앞에 붙인다.** 예외 없이.

---

## A. 매번 붙일 블록

```
[프로젝트 규격 — 반드시 지킬 것]

■ 환경
JSP + Servlet / MySQL 8.0 / Tomcat 10.1 (jakarta.servlet) / 파일 업로드는 cos-jakarta.jar
DB 접속은 careshare.common.DBConnectionMgr (싱글톤 커넥션 풀)을 쓴다. 직접 DriverManager를 쓰지 않는다.

■ 패키지
careshare.common    회원, 태그, 알림, 파일, 우편번호
careshare.care      돌보미, 요청서, 공고, 연결, 대화, 추천
careshare.share     기관, 제품, 실물, 대여
careshare.community 게시글, 답변, 댓글, 태그, 도움됐어요, 신고

■ Bean
이미 만들어져 있다. 새로 만들지 말고 기존 것을 쓴다.
컬럼명과 필드명이 다르면 그건 틀린 것이다. DB 설계서의 컬럼 정의를 따른다.

■ Mgr(DAO) 작성 규칙 — 강사님 스타일
1) Connection con / PreparedStatement pstmt / ResultSet rs / String sql 을
   메서드 맨 위에 모두 = null 로 선언하고, try 안에서는 대입만 한다.
2) pstmt.setString() 인자에는 지역변수 대신 값을 직접 인라인으로 넣는다.
   (분기 판단에 다시 쓰는 값만 변수로 받는다)
3) insert / update / delete 계열 메서드의 반환 타입은 boolean 이 아니라 void 다.
4) 목록은 Vector<XxxBean> 으로 반환한다.
5) finally 에서 pool.freeConnection(con, pstmt, rs) 를 반드시 호출한다.
   한 곳이라도 빠뜨리면 커넥션 50개가 차면서 사이트 전체가 멈춘다.
6) ORDER BY 는 컬럼 번호로 쓴다. 예: order by 3 desc

■ 화면 작성 규칙
1) 모든 JSP 는 아래 두 줄로 감싼다. 헤더와 푸터를 직접 쓰지 않는다.
   <%@ include file="/inc/top.jsp" %>
   ... 본문 ...
   <%@ include file="/inc/bottom.jsp" %>
2) 경로는 항상 <%=request.getContextPath()%> 로 시작한다. 프로젝트명(careshare)을 경로에 넣지 않는다.
   CSS 는 /css/careshare.css 하나만 쓴다.
   새 색을 만들지 않는다. --mint, --mint-dark, --line, --sub, --danger 등 기존 변수만 쓴다.
   둥글기는 --r-pill / --r-sm / --r-md / --r-lg 네 가지만 쓴다.
3) 본문 폭은 1200px 고정(.wrap), PC 웹 기준이다. 반응형은 하지 않는다.
4) 이미 있는 클래스를 쓴다. 새 클래스를 만들기 전에 careshare.css 에 있는지 먼저 확인한다.
   .card .field .choice .seg .day .switch .btn .btn-primary .btn-ghost
   .badge .b-mint .b-yellow .b-gray .b-danger
   table.list .tabs .pager .empty .notice-line .toast
5) 이모지를 아이콘으로 쓰지 않는다. 인라인 SVG 를 쓴다.

■ 상태값
모두 영문 대문자 코드로 저장하고 화면에서 한글로 바꿔 표시한다.
임의로 새 코드를 만들지 않는다. DB 설계서 5장에 있는 값만 쓴다.

■ 날짜와 시각
날짜는 rs.getString() 으로 받아 String 필드에 담는다.
요일은 day_bit CHAR(7) 월화수목금토일 순서 비트 문자열이다. 예: 1010100 = 월·수·금
시각은 start_time / end_time TIME 두 컬럼이며 30분 단위다.
종료가 시작보다 이르면 자정을 넘은 것으로 본다(야간 돌봄).
```

---

## B. 여기에 덧붙일 것

A 블록 아래에 **작업하려는 테이블의 컬럼 정의를 DB 설계서에서 그대로 복사해 붙인다.**
이걸 빼먹으면 AI가 컬럼명을 지어내고, 그 코드는 실행하면 바로 오류가 난다.

```
[대상 테이블]
care_request — 돌봄 요청서
  request_no    INT          PK
  member_id     VARCHAR(20)  NN, FK member.member_id
  target_type   VARCHAR(10)  NN   SENIOR / DISABLED / INFANT / ETC
  ... (설계서 4장에서 그대로 복사)
```

---

## C. 이렇게 시킨다

```
(A 블록)
(B 컬럼 정의)

[할 일]
careshare.care 패키지에 RequestMgr 를 만들어줘.
메서드는 다음 네 개만 만든다.
  void insertRequest(CareRequestBean bean)
  CareRequestBean getRequest(int requestNo)
  Vector<CareRequestBean> listByMember(String memberId, String status)
  void updateStatus(int requestNo, String status)
request_option 은 건드리지 않는다. 그건 별도 메서드로 나중에 만든다.
```

**한 번에 하나씩 시킨다.** "요청서 작성 화면이랑 Mgr이랑 서블릿 다 만들어줘"라고 하면
300줄이 한꺼번에 나오고, 오류가 나면 어디를 봐야 할지 알 수 없게 된다.

---

## D. 받은 코드를 그냥 쓰지 않는다

| 확인할 것 | 왜 |
|---|---|
| 컬럼명이 설계서와 같은가 | AI가 가장 잘 틀리는 부분이다 |
| `freeConnection` 이 finally 에 있는가 | 빠지면 서비스가 멈춘다 |
| 상태 코드가 설계서 5장에 있는 값인가 | `'대기'`, `'WAIT'` 같은 걸 만들어 낸다 |
| 새 CSS 클래스나 새 색을 만들지 않았는가 | 화면마다 톤이 갈린다 |
| 내가 이 코드를 설명할 수 있는가 | **발표에서 질문을 받는다** |

마지막 줄이 가장 중요하다. 강사님이 AI 사용을 허락하셨다면 **다른 팀도 전부 AI를 쓴다.**
그러면 변별점은 "AI가 만들어준 걸 이해하고 설명할 수 있는가"가 된다.
이해가 안 되는 코드가 있으면 그 자리에서 AI에게 한 줄씩 설명을 시켜서 읽고 넘어간다.

---

## E. 팀 규칙

1. **공통 파일은 팀장만 고친다** — `careshare.css`, `top.jsp`, `bottom.jsp`, Bean 25개, `DBConnectionMgr`
   고칠 일이 생기면 팀장에게 말한다. 각자 고치면 다음 사람이 덮어쓴다.
2. **매일 저녁 코드를 합친다** — 주 1회로 미루면 그 주가 통째로 날아간다.
3. **DB 구조를 바꿔야 하면 먼저 말한다** — 컬럼 하나를 말없이 추가하면 남의 코드가 깨진다.
4. **4주차에는 새 기능을 만들지 않는다** — 통합, 버그, 시연 데이터, 발표 자료만 한다.

---

## F. 화면 담당

화면 26개를 전부 만든다. 자세한 내용은 **업무 분담서** 를 본다.

| 담당 | 화면 번호 | 주로 다루는 테이블 |
|---|---|---|
| 케어 ① (팀장) | 1 · 2 · 4 · 4-1 · 5 · 17 · 22 | member, care_request, request_option, recommend, tag, zipcode |
| 케어 ② | 3 · 6 · 7 · 8 · 9 · 9-1 · 18 | caregiver, caregiver_option, job_post, care_link, chat_message, board_tag |
| 쉐어 ① | 10 · 11 · 12 · 13 · 19 · 24 | agency, return_alert, answer, comment, helpful, report |
| 쉐어 ② | 14 · 15 · 16 · 20 · 21 · 23 | product, item, rental, alarm, upload_file, board |

`product` · `item` · `rental` 세 테이블은 쉐어 ①②가 같이 쓴다.
쉐어 ① 은 **조회와 신청**, 쉐어 ② 는 **등록과 처리** 를 맡는다.
시작 전에 둘이 Mgr 메서드 이름을 맞춘다.

---

## G. 견본 코드 — 이걸 보고 따라 만든다

글로 된 규칙보다 **돌아가는 코드 한 벌**이 낫습니다. 아래 두 파일이 견본입니다.

| 견본 | 무엇의 본보기인가 |
|---|---|
| `src/main/java/careshare/common/MemberMgr.java` | **모든 Mgr(DAO) 의 본보기.** 위 A 블록의 여섯 가지 규칙이 전부 들어 있습니다 |
| `src/main/webapp/member/loginProc.jsp` | **모든 처리 파일(Proc) 의 본보기** |
| `src/main/java/careshare/care/RequestMgr.java` | 여러 개짜리 선택 항목(`request_option`)을 함께 다루는 Mgr |
| `src/main/webapp/care/requestProc.jsp` | 저장한 뒤 다른 Mgr 를 이어서 부르는 Proc |

AI 에게 시킬 때는 A 블록과 함께 **`MemberMgr.java` 를 통째로 붙여 주고**
"이 스타일 그대로 `XxxMgr` 를 만들어라" 하면 됩니다. 말로 설명하는 것보다 훨씬 정확합니다.

`MemberMgr`(20개) · `RecommendMgr`(20개) · `RequestMgr`(25개) 는 실제 DB 에 붙여 검사했고 전부 통과했습니다.
자세한 내용은 `검증결과.md` 를 보세요.

### 처리 파일(Proc)을 만들 때 꼭 지킬 것

1. **화면이 없습니다.** `top.jsp` 를 넣지 않습니다.
2. **HTML 을 한 글자도 출력하지 않습니다.** 출력하면 `sendRedirect` 가 실패합니다.
3. 일을 마치면 **반드시** `response.sendRedirect` 로 갈 화면을 정해 줍니다.
4. 화면에서 한 검사(중복 확인 같은 것)를 **서버에서 한 번 더** 합니다. 화면 검사는 건너뛸 수 있습니다.
5. 세션에 담는 이름은 `top.jsp` 가 읽는 것과 똑같이 맞춥니다.
   `idKey` / `typeKey` / `nameKey` / `guKey` — 하나라도 다르면 헤더에 로그인 표시가 안 나옵니다.
