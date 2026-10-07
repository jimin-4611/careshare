# 케어쉐어 사용 안내 — 커뮤니티
# 형식은 care_request.md 맨 위 설명을 본다. page 자리의 '*' 는 어느 화면에서나 보이는 곳(상단 메뉴 등)이다.

## 커뮤니티 글 보기 · 찾기
keywords: 커뮤니티, 게시판, 게시글, 글 보기, 글 찾, 글을 찾, 글 검색, 카테고리, 인기 글, 도움됨 순, 최신 순, 답변 없는, 태그로, 우리 동네, 다른 사람 글
roles: ALL
answer: 상단 메뉴의 '커뮤니티'로 들어가면 카테고리별 글과 최근 글, 도움이 많이 된 글, 답변이 없는 질문을 볼 수 있습니다. 카테고리를 누르면 글 목록이 열리고, 목록에서 '최신 순·도움됨 순·조회 순·답변 없는 글'로 정렬하거나 검색창, 상황 태그, '우리 동네만 보기'로 좁힐 수 있습니다. 글 제목을 누르면 상세 내용을 읽을 수 있습니다.
steps:
- * | header nav a[href$='/community/home.jsp'] | 상단 메뉴의 '커뮤니티'를 누릅니다
- /community/home.jsp | a.cc | 보고 싶은 카테고리를 누릅니다
- /community/list.jsp | a[href*='read.jsp?board_no='] | 읽을 글을 누릅니다

## 커뮤니티 글 쓰기
keywords: 글 쓰기, 글쓰기, 글을 쓰, 글을 올, 글 올리, 게시글 작성, 질문 올리, 질문을 올, 사진 올리, 고민, 후기 올리, 글 작성, 글은 어떻게 써, 글을 어떻게, 글 어떻게 써
roles: ALL
answer: 커뮤니티 화면 오른쪽의 '글 쓰기'를 누르세요(로그인 필요). '어떤 글인가요'에서 종류를 고르고, 제목과 내용(필수)을 적습니다. 상황 태그와 사진은 선택이고, 마지막에 '올리기'를 누르면 등록됩니다. 질문 글에는 다른 회원이 답변할 수 있습니다.
steps:
- * | header nav a[href$='/community/home.jsp'] | 상단 메뉴의 '커뮤니티'를 누릅니다
- /community/home.jsp | a[href$='/community/write.jsp'] | '글 쓰기'를 누릅니다
- /community/write.jsp | form button[name='act'][value='insert'] | 내용을 적고 '올리기'를 누릅니다

## 글 고치기 · 삭제
keywords: 글 수정, 글 고치, 글을 고, 글을 수정, 글 삭제, 글을 삭제, 내 글, 쓴 글, 게시글 수정, 게시글 삭제, 글 지우
roles: ALL
answer: 내가 쓴 글을 열면 오른쪽 위에 '수정' 버튼이 보입니다. '수정'을 누르면 글 고치기 화면이 열리고, 내용을 바꾼 뒤 '고치기'를 누르면 됩니다. 글을 지우려면 같은 화면의 '삭제'를 누르세요. 내가 쓴 글만 고치거나 지울 수 있습니다.
steps:
- * | header nav a[href$='/community/home.jsp'] | 상단 메뉴의 '커뮤니티'를 누릅니다
- /community/home.jsp | a[href*='read.jsp?board_no='] | 고칠 내 글을 엽니다
- /community/read.jsp | a[href*='write.jsp?board_no='] | '수정'을 누릅니다

## 댓글 · 도움됐어요 · 답변 채택
keywords: 댓글, 댓글 달, 댓글을 달, 도움됐어요, 도움 됐어요, 좋아요, 답변 달, 답변을 달, 답변 채택, 채택, 답변하기
roles: ALL
answer: 글 상세 화면에서 댓글을 쓰고 '댓글 등록'을 누릅니다(로그인 필요). 도움이 된 글이나 답변에는 '도움됐어요'를 누를 수 있습니다. 질문 글에는 '답변'이 달리고, 질문한 사람은 가장 도움이 된 답변에 '이 답변 채택'을 눌러 채택할 수 있습니다. 내 댓글은 '삭제'로 지웁니다.
steps:
- * | header nav a[href$='/community/home.jsp'] | 상단 메뉴의 '커뮤니티'를 누릅니다
- /community/home.jsp | a[href*='read.jsp?board_no='] | 글을 하나 엽니다
- /community/read.jsp | form[action*='commentProc.jsp'] button.btn-primary | 댓글을 적고 '댓글 등록'을 누릅니다

## 알림 보기
keywords: 알림, 알림 확인, 알림을 확인, 알림 보기, 종 모양, 모두 읽음, 읽음, 새 알림, 안 읽은
roles: ALL
answer: 상단의 종 모양 아이콘을 누르면 알림 목록이 열립니다. 안 읽은 알림 개수는 아이콘에 숫자로 보이고, '전체·돌봄·복지용구·커뮤니티'로 나눠 볼 수 있습니다. 알림을 누르면 그 내용이 있는 화면으로 이동하며 읽음으로 바뀌고, '모두 읽음'으로 한 번에 읽음 처리할 수 있습니다. 로그인한 뒤에 보입니다.
steps:
- * | .header-actions a.bell[href$='/alarm/list.jsp'] | 상단의 종 모양 아이콘을 누릅니다
- /alarm/list.jsp | a[href*='alarmProc.jsp?act=readall'] | 필요하면 '모두 읽음'을 누릅니다

## 신고하기
keywords: 신고, 신고하기, 불량, 사기, 욕설, 신고 방법, 신고할, 이상한 글, 이상한 사람
roles: ALL
answer: 로그인한 상태에서 상단의 깃발 모양 아이콘을 누르면 신고 화면으로 갑니다. 게시글, 기관, 돌보미와의 매칭(대화방·매칭 상세) 화면에서는 그 대상의 신고 화면으로 바로 연결되고, 대화방과 매칭 상세에는 '신고'나 '신고하기' 버튼도 있습니다. 신고할 대상과 이유를 적고 '신고하기'를 누르면 접수됩니다.
steps:
- * | .header-actions a[href*='report.jsp'] | 상단의 깃발 아이콘을 누릅니다
- /community/report.jsp | #reportForm button[type='submit'] | 내용을 적고 '신고하기'를 누릅니다
