-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 3차 (케어 ① 화면, 10월 7일)
--
--  이 파일이 하는 일 : 요청서 작성 · 추천 목록 · 마이페이지 · 주소 찾기 화면의
--                     처음 문구 83줄을 site_text 표에 넣는다. 처음 문구는 화면에 있던 글자 그대로다.
--    care/requestform 32줄 · care/recommend 17줄 · mypage 30줄 · member/zipcode 4줄
--
--  ★ add_site_text.sql 을 먼저 돌린 뒤에 돌린다 (그 파일이 site_text 표를 만든다).
--  ★ 표 구조는 바꾸지 않는다. 문구 줄만 넣는다.
--  ★ 두 번 돌려도 괜찮다. 이미 있는 문구는 넣지 않는다(INSERT IGNORE).
--  ★ table.sql 에도 같은 줄이 들어 있으므로 DB 를 새로 올리는 경우에는 이 파일이 필요 없다.
--
--  HeidiSQL 에서 돌리는 법
--    1) 서버 DB 에 접속한다
--    2) 위쪽 메뉴 "파일" → "SQL 파일 불러오기..." 로 이 파일을 연다
--    3) 키보드 F9 (또는 위쪽 파란 ▶ 실행 버튼) 를 누른다
--    4) 맨 아래 결과 칸에 화면 네 줄과 문구 수가 나오면 끝이다
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES
('care.requestform.head.title', 'care/requestform', '맨 위 제목 (새로 쓸 때)', '돌봄 요청서 작성', 'N', 1),
('care.requestform.head.title.edit', 'care/requestform', '맨 위 제목 (고칠 때)', '돌봄 요청서 고치기', 'N', 2),
('care.requestform.head.desc', 'care/requestform', '맨 위 설명 (새로 쓸 때)', '돌봄 대상과 필요한 도움, 일정을 입력하면 조건에 맞는 돌보미를 추천해드려요. 기타 입력은 돌보미에게 그대로 전달됩니다.', 'N', 3),
('care.requestform.head.desc.edit', 'care/requestform', '맨 위 설명 (고칠 때)', '고친 내용으로 추천을 다시 계산합니다. 매칭이 확정되기 전까지만 고치실 수 있어요.', 'N', 4),
('care.requestform.target.title', 'care/requestform', '1. 돌봄 대상 — 제목', '돌봄 대상', 'N', 5),
('care.requestform.help.title', 'care/requestform', '2. 필요한 도움 — 제목', '필요한 도움', 'N', 6),
('care.requestform.schedule.title', 'care/requestform', '3. 지역과 일정 — 제목', '지역과 일정', 'N', 7),
('care.requestform.cond.title', 'care/requestform', '4. 희망 조건 — 제목', '희망 조건', 'N', 8),
('care.requestform.situation.title', 'care/requestform', '5. 상황 설명 — 제목', '상황 설명', 'N', 9),
('care.requestform.offer.title', 'care/requestform', '6. 제안 받기 설정 — 제목', '제안 받기 설정', 'N', 10),
('care.requestform.help.sub', 'care/requestform', '2. 필요한 도움 — 제목 옆 안내', '복수 선택 · 대상에 따라 항목이 달라져요', 'N', 11),
('care.requestform.help.hint', 'care/requestform', '2. 필요한 도움 — 아래 안내', '먼저 대상 구분을 선택하면 관련 항목이 표시됩니다.', 'N', 12),
('care.requestform.situation.sub', 'care/requestform', '5. 상황 설명 — 제목 옆 안내', '돌보미에게 그대로 전달돼요', 'N', 13),
('care.requestform.suggest.title', 'care/requestform', '자동 제안 태그 — 제목', '자동 제안 상황 태그', 'N', 14),
('care.requestform.suggest.desc', 'care/requestform', '자동 제안 태그 — 제목 옆 안내', '— 클릭하면 확정 태그에 추가돼요', 'N', 15),
('care.requestform.manual.title', 'care/requestform', '태그 목록에서 고르기 — 제목', '목록에서 고르기', 'N', 16),
('care.requestform.manual.hint', 'care/requestform', '태그 목록에서 고르기 — 안내', '고르신 대상에 맞는 태그만 보여드립니다. 눌러서 넣고 빼실 수 있어요. 넣은 태그에는 [[✓]] 가 붙습니다.', 'N', 17),
('care.requestform.offer.label', 'care/requestform', '6. 제안 받기 — 켜고 끄는 항목', '돌보미의 먼저 제안 받기', 'N', 18),
('care.requestform.offer.desc', 'care/requestform', '6. 제안 받기 — 설명', '꺼두면 추천·검색에는 노출되지만 제안은 받지 않고, 내가 먼저 연락한 돌보미와만 대화할 수 있어요.', 'N', 19),
('care.requestform.flow.title', 'care/requestform', '오른쪽 — 매칭 진행 순서 제목', '매칭 진행 순서', 'N', 20),
('care.requestform.flow.1', 'care/requestform', '오른쪽 — 진행 순서 1 이름', '요청서 작성', 'N', 21),
('care.requestform.flow.1.desc', 'care/requestform', '오른쪽 — 진행 순서 1 설명', '지금 이 단계예요', 'N', 22),
('care.requestform.flow.2', 'care/requestform', '오른쪽 — 진행 순서 2 이름', '상황 태그 확인', 'N', 23),
('care.requestform.flow.2.desc', 'care/requestform', '오른쪽 — 진행 순서 2 설명', '자동 제안 태그를 확정해요', 'N', 24),
('care.requestform.flow.3', 'care/requestform', '오른쪽 — 진행 순서 3 이름', '돌보미 추천', 'N', 25),
('care.requestform.flow.3.desc', 'care/requestform', '오른쪽 — 진행 순서 3 설명', '점수순 상위 10건 추천', 'N', 26),
('care.requestform.flow.4', 'care/requestform', '오른쪽 — 진행 순서 4 이름', '문의·돌봄 요청', 'N', 27),
('care.requestform.flow.4.desc', 'care/requestform', '오른쪽 — 진행 순서 4 설명', '대화방에서 조율해요', 'N', 28),
('care.requestform.flow.5', 'care/requestform', '오른쪽 — 진행 순서 5 이름', '매칭 확정', 'N', 29),
('care.requestform.flow.5.desc', 'care/requestform', '오른쪽 — 진행 순서 5 설명', '수락 시 연락처가 공개돼요', 'N', 30),
('care.requestform.summary.title', 'care/requestform', '오른쪽 — 입력 요약 제목', '입력 요약', 'N', 31),
('care.requestform.notice', 'care/requestform', '오른쪽 — 아래 안내', '요청서를 등록하면 승인·활동 중이며 조건에 맞는 돌보미를 대상으로 추천이 계산돼요. 이후 프로필 수정이나 돌보미 승인 상태 변경 시 추천 결과는 자동으로 갱신됩니다.', 'N', 32),
('care.recommend.crumb', 'care/recommend', '맨 위 길 표시', '추천 돌보미', 'N', 1),
('care.recommend.head.title', 'care/recommend', '맨 위 제목', '이 요청에 맞는 돌보미', 'N', 2),
('care.recommend.head.desc', 'care/recommend', '맨 위 설명', '요청서에 적으신 조건과 얼마나 맞는지 100점으로 계산했습니다. 점수 아래에 이유를 함께 적었습니다.', 'N', 3),
('care.recommend.limit.max', 'care/recommend', '문의 한도 — 최대 인원 ({n} 은 인원)', '한 요청서에서 동시에 문의할 수 있는 돌보미는 [[최대 {n}명]]입니다.', 'N', 4),
('care.recommend.limit.now', 'care/recommend', '문의 한도 — 지금 대화 중 ({n} 은 인원)', '지금 [[{n}명]]과 대화 중입니다.', 'N', 5),
('care.recommend.limit.full', 'care/recommend', '문의 한도 — 꽉 찼을 때', '더 문의하시려면 기존 대화를 하나 끝내 주세요.', 'N', 6),
('care.recommend.none.title', 'care/recommend', '추천 0명 — 제목', '조건에 맞는 돌보미를 아직 찾지 못했습니다', 'N', 7),
('care.recommend.none.desc', 'care/recommend', '추천 0명 — 설명', '요청하신 요일과 시각에 맞출 수 있는 분이 지금은 없습니다.\n아래를 조금 넓히시면 찾을 수 있습니다.', 'Y', 8),
('care.recommend.none.tips', 'care/recommend', '추천 0명 — 넓혀 볼 조건 (한 줄에 하나)', '· [[요일]]을 줄여 보세요 — 요청 요일의 절반 이상 가능한 분만 추천합니다\n· [[시각]]을 넓혀 보세요 — 요청 시간의 절반 이상 겹치는 분만 추천합니다\n· [[지역]]을 옆 구까지 넓혀 보세요\n· [[필요한 도움]]에서 꼭 필요하지 않은 항목을 빼 보세요', 'Y', 9),
('care.recommend.req.title', 'care/recommend', '오른쪽 — 요청서 내용 제목', '요청서 내용', 'N', 10),
('care.recommend.sit.title', 'care/recommend', '오른쪽 — 많이 빌리는 용품 제목', '이 상황에서 많이 빌리는 용품', 'N', 11),
('care.recommend.sit.none', 'care/recommend', '오른쪽 — 많이 빌리는 용품 없을 때', '아직 모을 만한 대여 기록이 없습니다.', 'N', 12),
('care.recommend.sit.none.tag', 'care/recommend', '오른쪽 — 용품 없을 때 덧붙임 (상황 태그가 없을 때)', '요청서에 상황 태그를 적으시면 보여 드립니다.', 'N', 13),
('care.recommend.sit.desc', 'care/recommend', '오른쪽 — 많이 빌리는 용품 설명', '같은 상황 태그를 적으신 분들이 실제로 빌린 용품입니다. 부산 전체 기준입니다.', 'N', 14),
('care.recommend.bars.title', 'care/recommend', '오른쪽 — 점수 설명 제목', '점수는 이렇게 매깁니다', 'N', 15),
('care.recommend.bars.desc', 'care/recommend', '오른쪽 — 점수 설명 위 안내', '요청서를 고치시면 점수가 다시 계산됩니다.', 'N', 16),
('care.recommend.bars.note', 'care/recommend', '오른쪽 — 점수 설명 아래 안내', '일정은 요청 시간 중 돌보미가 가능한 시간이 차지하는 비율로 계산합니다. 자정을 넘는 야간 돌봄도 맞게 계산됩니다.', 'N', 17),
('mypage.head.title', 'mypage', '맨 위 제목', '마이페이지', 'N', 1),
('mypage.head.desc', 'mypage', '맨 위 설명', '내 요청서와 매칭, 대여 내역, 돌봄 프로필과 회원 정보를 관리합니다.', 'N', 2),
('mypage.info.title', 'mypage', '회원 정보 — 제목', '회원 정보', 'N', 3),
('mypage.info.desc', 'mypage', '회원 정보 — 설명', '아이디와 회원 유형은 바꿀 수 없습니다.', 'N', 4),
('mypage.info.zip.note', 'mypage', '회원 정보 — 새 주소를 고른 뒤 안내', '새 주소를 골랐습니다. 상세 주소를 확인하신 뒤 저장을 눌러 주세요.', 'N', 5),
('mypage.info.grade.note', 'mypage', '회원 정보 — 장기요양등급 안내', '표시해 두시면 용품을 찾으실 때 급여가 적용되는 기관을 먼저 보여 드립니다. 이 항목은 동의하신 경우에만 저장됩니다.', 'N', 6),
('mypage.pw.title', 'mypage', '비밀번호 바꾸기 — 제목', '비밀번호 바꾸기', 'N', 7),
('mypage.leave.title', 'mypage', '회원 탈퇴 — 제목', '회원 탈퇴', 'N', 8),
('mypage.leave.desc', 'mypage', '회원 탈퇴 — 설명', '진행 중인 매칭이나 대여(승인 대기·수령 대기·대여 중·연체)가 있으면 탈퇴하실 수 없습니다. 쓰신 글과 후기는 남고, 작성자는 "탈퇴한 회원" 으로 보입니다.', 'N', 9),
('mypage.profile.target.title', 'mypage', '돌봄 프로필 — 돌봄이 필요한 분 제목', '돌봄이 필요한 분', 'N', 10),
('mypage.profile.target.desc', 'mypage', '돌봄 프로필 — 돌봄이 필요한 분 설명', '여러 분을 고를 수 있습니다. 커뮤니티 홈의 맞춤 글과 돌보미 추천에 쓰입니다.', 'N', 11),
('mypage.profile.gu.title', 'mypage', '돌봄 프로필 — 활동 지역 제목', '활동 지역', 'N', 12),
('mypage.profile.gu.desc', 'mypage', '돌봄 프로필 — 활동 지역 설명', '돌보미 추천과 용품 찾기의 기본 지역입니다. 부산광역시 안에서 고릅니다.', 'N', 13),
('mypage.profile.tag.title', 'mypage', '돌봄 프로필 — 관심 태그 제목', '관심 태그', 'N', 14),
('mypage.profile.tag.desc', 'mypage', '돌봄 프로필 — 관심 태그 설명', '고른 태그의 글이 커뮤니티 홈에 먼저 나옵니다. 알림을 끈 태그도 커뮤니티 홈에는 그대로 반영됩니다.', 'N', 15),
('mypage.profile.alarm.label', 'mypage', '돌봄 프로필 — 알림 받기 안내', '알림 받기 — 이 태그의 새 글이 올라오면 알려 드립니다', 'N', 16),
('mypage.trust.rent.title', 'mypage', '신뢰 등급 — 대여 등급 제목', '대여 신뢰 등급 — 산정 근거', 'N', 17),
('mypage.trust.match.title', 'mypage', '신뢰 등급 — 매칭 등급 제목', '매칭 신뢰 등급 — 산정 근거', 'N', 18),
('mypage.trust.note', 'mypage', '신뢰 등급 — 아래 안내', '등급은 반납 처리, 연체 발생, 매칭 취소·완료 때마다 다시 매겨집니다. 주의 등급은 동시 대여 1건·동시 문의 3명으로 제한되고, 제한 등급은 일정 기간 새 신청을 하실 수 없습니다.', 'N', 19),
('mypage.rental.none', 'mypage', '대여 내역 — 없을 때', '아직 대여하신 물품이 없습니다.', 'N', 20),
('mypage.review.none', 'mypage', '후기 쓸 것 — 없을 때', '후기를 기다리는 건이 없습니다.', 'N', 21),
('mypage.alert.none', 'mypage', '반납 알림 신청 — 없을 때', '알림을 신청한 물품이 없습니다.', 'N', 22),
('mypage.alert.none.desc', 'mypage', '반납 알림 신청 — 없을 때 안내', '빌릴 수 있는 실물이 없을 때 물품 화면에서 반납 알림을 신청하실 수 있습니다.', 'N', 23),
('mypage.answer.none', 'mypage', '내 활동 — 쓴 답변 없을 때', '아직 쓰신 답변이 없습니다.', 'N', 24),
('mypage.comment.none', 'mypage', '내 활동 — 쓴 댓글 없을 때', '아직 쓰신 댓글이 없습니다.', 'N', 25),
('mypage.reply.recent', 'mypage', '내 활동 — 일부만 보일 때 ({n} 은 개수)', '최근 {n}개만 보여 드립니다.', 'N', 26),
('mypage.post.none', 'mypage', '내 활동 — 쓴 글 없을 때', '아직 쓰신 글이 없습니다.', 'N', 27),
('mypage.match.none', 'mypage', '문의·매칭 내역 — 없을 때', '아직 문의하거나 제안받은 돌보미가 없습니다.', 'N', 28),
('mypage.match.none.desc', 'mypage', '문의·매칭 내역 — 없을 때 안내', '요청서의 추천 목록에서 돌보미에게 문의하실 수 있습니다.', 'N', 29),
('mypage.request.none', 'mypage', '내 요청서 — 없을 때', '아직 쓰신 요청서가 없습니다.\n요청서를 쓰시면 조건에 맞는 돌보미를 점수 순으로 찾아 드립니다.', 'Y', 30),
('member.zipcode.title', 'member/zipcode', '맨 위 제목', '주소 찾기', 'N', 1),
('member.zipcode.desc', 'member/zipcode', '맨 위 설명', '동 이름을 적고 찾기를 누르신 뒤, 목록에서 고르시면 됩니다.\n케어쉐어는 부산광역시 안에서만 이용하실 수 있습니다.', 'Y', 2),
('member.zipcode.before', 'member/zipcode', '찾기 전 안내', '동 이름을 적어 주세요.\n예를 들어 "좌동" 처럼 적으시면 됩니다.', 'Y', 3),
('member.zipcode.none', 'member/zipcode', '찾은 주소가 없을 때', '찾으시는 주소가 없습니다.\n동 이름만 적어 보세요. 예 : 좌동\n케어쉐어는 부산 안에서만 이용하실 수 있습니다.', 'Y', 4);

-- 확인
SELECT page_key 화면, count(*) 문구수
  FROM site_text
 WHERE page_key IN ('care/requestform', 'care/recommend', 'mypage', 'member/zipcode')
 GROUP BY page_key
 ORDER BY 1;
