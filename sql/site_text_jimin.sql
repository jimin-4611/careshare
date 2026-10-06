-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 화면 안내 문구 (케어 ② 지민 담당 화면 12개) (10월 6일)
--
--  이 파일이 하는 일 : 케어 ② 화면 12개의 처음 문구를 site_text 표에 넣는다.
--                     처음 문구는 원래 화면에 박혀 있던 글자 그대로다.
--     care/requestlist · care/caregiverlist · care/caregiverprofile · care/caregivermypage
--     care/jobpost · member/caregiverjoin · care/chatlist · care/chat
--     care/matchdetail · care/offer · care/requestsend · community/list
--     (+ community/write 의 공지 체크 칸 문구 3줄)
--
--  ★ add_site_text.sql 을 먼저 돌린 뒤에 돌린다 (그 파일이 site_text 표를 만든다).
--  ★ 표 구조는 바꾸지 않는다. 문구 줄만 넣는다. table.sql 은 고치지 않았다.
--  ★ 두 번 돌려도 괜찮다. 이미 있는 문구는 넣지 않는다(INSERT IGNORE). 관리자가 고친 문구도 지켜진다.
--
--  코드에 그대로 둔 것 : 버튼·링크 글자, 입력칸 라벨과 선택지 이름, 뱃지, 경로 표시(crumb),
--                       alert·토스트·처리 결과 메시지, placeholder, DB 에서 나오는 값
--
--  HeidiSQL 에서 돌리는 법
--    1) 서버 DB 에 접속한다 (왼쪽에서 careshare 가 선택돼 있는지 꼭 확인)
--    2) 위쪽 메뉴 "파일" → "SQL 파일 불러오기..." 로 이 파일을 연다
--    3) 키보드 F9 (또는 위쪽 파란 ▶ 실행 버튼) 를 누른다
--    4) 맨 아래 결과 칸에서 화면별 문구 수를 확인한다
-- ════════════════════════════════════════════════════════════
USE careshare;

INSERT IGNORE INTO `site_text` (`text_key`, `page_key`, `label`, `content`, `multi_yn`, `sort_no`) VALUES

-- ── 열린 요청서 (care/requestlist) ──
('care.requestlist.head.title',  'care/requestlist', '맨 위 제목',                '지금 돌보미를 찾는 요청', 'N', 1),
('care.requestlist.head.desc',   'care/requestlist', '맨 위 설명',                '마음에 드는 요청에 먼저 제안하실 수 있습니다. 보호자의 실명과 상세 주소는 매칭 확정 뒤에 공개됩니다.', 'N', 2),
('care.requestlist.count',       'care/requestlist', '열린 요청 수 ({n} 자리)',   '열린 요청 {n}건', 'N', 3),
('care.requestlist.empty.title', 'care/requestlist', '요청서 없을 때 — 제목',     '지금 열린 요청서가 없습니다', 'N', 4),
('care.requestlist.empty.desc',  'care/requestlist', '요청서 없을 때 — 설명',     '조건을 줄여 보시거나, 구직 공고를 올려 두시면 보호자가 먼저 찾아옵니다.', 'N', 5),

-- ── 돌보미 찾기 (care/caregiverlist) ──
('care.caregiverlist.head.title',  'care/caregiverlist', '맨 위 제목',               '돌보미 찾기', 'N', 1),
('care.caregiverlist.head.desc',   'care/caregiverlist', '맨 위 설명',               '요청서를 쓰시면 조건에 맞는 분을 점수 순으로 찾아 드립니다. 여기서는 그냥 둘러보실 수 있습니다.', 'N', 2),
('care.caregiverlist.filter.title','care/caregiverlist', '조건 좁히기 — 제목',       '조건으로 좁히기', 'N', 3),
('care.caregiverlist.count',       'care/caregiverlist', '돌보미 수 ({n} 자리)',     '모두 {n}명', 'N', 4),
('care.caregiverlist.empty.title', 'care/caregiverlist', '돌보미 없을 때 — 제목',    '조건에 맞는 돌보미가 없습니다', 'N', 5),
('care.caregiverlist.empty.desc',  'care/caregiverlist', '돌보미 없을 때 — 설명',    '조건을 줄여 보시거나, 요청서를 써서 돌보미의 제안을 기다려 보세요.', 'N', 6),

-- ── 돌보미 프로필 (care/caregiverprofile) ──
('care.caregiverprofile.head.title',  'care/caregiverprofile', '맨 위 제목',                      '돌보미 프로필', 'N', 1),
('care.caregiverprofile.head.desc',   'care/caregiverprofile', '맨 위 설명',                      '매칭이 확정되기 전에는 실명과 연락처가 공개되지 않습니다.', 'N', 2),
('care.caregiverprofile.cond.title',  'care/caregiverprofile', '가능 조건 — 제목',                '모집 공고서', 'N', 3),
('care.caregiverprofile.exp.title',   'care/caregiverprofile', '돌봄 경험 — 제목',                '돌봄 경험', 'N', 4),
('care.caregiverprofile.exp.desc',    'care/caregiverprofile', '돌봄 경험 — 설명',                '본인이 등록한 것과 매칭이 완료될 때마다 자동으로 쌓인 것이 함께 표시됩니다.', 'N', 5),
('care.caregiverprofile.exp.none',    'care/caregiverprofile', '돌봄 경험 — 없을 때',             '등록된 경험 태그가 없습니다.', 'N', 6),
('care.caregiverprofile.cert.title',  'care/caregiverprofile', '자격과 경력 — 제목',              '자격과 경력', 'N', 7),
('care.caregiverprofile.cert.none',   'care/caregiverprofile', '자격과 경력 — 자격 없을 때',      '보유 자격 없음', 'N', 8),
('care.caregiverprofile.career.none', 'care/caregiverprofile', '자격과 경력 — 경력 없을 때',      '기재된 경력 사항이 없습니다.', 'N', 9),
('care.caregiverprofile.cert.note',   'care/caregiverprofile', '자격과 경력 — 안내',              '자격증 사본은 관리자만 확인할 수 있습니다.', 'N', 10),
('care.caregiverprofile.intro.title', 'care/caregiverprofile', '자기소개 — 제목',                 '자기소개', 'N', 11),
('care.caregiverprofile.intro.none',  'care/caregiverprofile', '자기소개 — 없을 때',              '등록된 자기소개가 없습니다.', 'N', 12),
('care.caregiverprofile.review.title','care/caregiverprofile', '후기 — 제목',                      '돌보미 후기', 'N', 13),
('care.caregiverprofile.review.none', 'care/caregiverprofile', '후기 — 없을 때',                  '아직 등록된 돌봄 후기가 없습니다.', 'N', 14),
('care.caregiverprofile.why.title',   'care/caregiverprofile', '추천 이유 — 제목',                '이 돌보미를 추천한 이유', 'N', 15),
('care.caregiverprofile.act.title',   'care/caregiverprofile', '연락하기 — 제목',                 '연락하기', 'N', 16),
('care.caregiverprofile.act.noreq',   'care/caregiverprofile', '연락하기 — 요청서 없을 때 안내',  '문의는 모집 중인 요청서가 있어야 시작할 수 있습니다.', 'N', 17),
('care.caregiverprofile.act.self',    'care/caregiverprofile', '연락하기 — 내 프로필일 때',       '내 공개 프로필입니다. 보호자에게는 이렇게 보입니다.', 'N', 18),
('care.caregiverprofile.act.closed',  'care/caregiverprofile', '연락하기 — 문의 못 받을 때',      '지금은 문의를 받을 수 없는 돌보미입니다.', 'N', 19),
('care.caregiverprofile.act.note',    'care/caregiverprofile', '연락하기 — 아래 안내',            '매칭이 확정되면 실명, 연락처, 상세 주소가 서로에게 공개됩니다.\n같은 요청서에서 동시에 문의할 수 있는 돌보미는 최대 5명입니다.', 'Y', 20),
('care.caregiverprofile.job.title',   'care/caregiverprofile', '구직 공고 — 제목',                '현재 구직 공고', 'N', 21),

-- ── 돌보미 마이페이지 (care/caregivermypage) ──
('care.caregivermypage.head.title',        'care/caregivermypage', '맨 위 제목',                   '돌보미 마이페이지', 'N', 1),
('care.caregivermypage.head.desc',         'care/caregivermypage', '맨 위 설명',                   '내 프로필과 매칭 현황을 한 곳에서 봅니다.', 'N', 2),
('care.caregivermypage.record.title',      'care/caregivermypage', '내 기록 — 제목',               '내 기록', 'N', 3),
('care.caregivermypage.state.pending',     'care/caregivermypage', '상태 안내 — 승인 대기',        '관리자가 등록 내용을 확인하고 있습니다. 승인되면 알림으로 알려 드리며, 그 전에는 추천과 검색에 나오지 않습니다.', 'N', 4),
('care.caregivermypage.state.rejected',    'care/caregivermypage', '상태 안내 — 반려 (앞부분)',    '등록이 반려되었습니다.', 'N', 5),
('care.caregivermypage.state.rejectfix',   'care/caregivermypage', '상태 안내 — 반려 (뒷부분)',    '내용을 고쳐 다시 내 주세요.', 'N', 6),
('care.caregivermypage.state.active',      'care/caregivermypage', '상태 안내 — 활동 중',          '활동 상태 입니다. 조건에 맞는 요청서의 추천에 공고가 노출됩니다.', 'N', 7),
('care.caregivermypage.state.rest',        'care/caregivermypage', '상태 안내 — 쉬어가기',         '쉬어가기 상태입니다. 다시 활동하기 전까지 추천과 검색에 공고가 나오지 않습니다.', 'N', 8),
('care.caregivermypage.askclose',          'care/caregivermypage', '공고 마감 묻기',               '매칭이 확정된 건이 있습니다. 모집 중인 구직 공고도 마감할까요?', 'N', 9),
('care.caregivermypage.post.empty.title',  'care/caregivermypage', '내 공고 없을 때 — 제목',       '올린 공고가 없습니다', 'N', 10),
('care.caregivermypage.post.empty.desc',   'care/caregivermypage', '내 공고 없을 때 — 설명',       '공고를 올리시면 보호자가 조건을 보고 먼저 요청을 보낼 수 있습니다.', 'N', 11),
('care.caregivermypage.review.empty.title','care/caregivermypage', '받은 후기 없을 때 — 제목',     '아직 받은 후기가 없습니다', 'N', 12),
('care.caregivermypage.review.empty.desc', 'care/caregivermypage', '받은 후기 없을 때 — 설명',     '돌봄이 끝나고 보호자가 후기를 남기면 여기에 나옵니다.', 'N', 13),
('care.caregivermypage.link.empty.title',  'care/caregivermypage', '진행 중 매칭 없을 때 — 제목',  '진행 중인 매칭이 없습니다', 'N', 14),
('care.caregivermypage.link.empty.desc',   'care/caregivermypage', '진행 중 매칭 없을 때 — 설명',  '보호자가 제안을 수락하면 여기에 나옵니다.', 'N', 15),
('care.caregivermypage.wait.empty.title',  'care/caregivermypage', '문의·제안 없을 때 — 제목',     '주고받은 문의·제안이 없습니다', 'N', 16),
('care.caregivermypage.wait.empty.desc',   'care/caregivermypage', '문의·제안 없을 때 — 설명',     '열린 요청서에서 먼저 제안해 보세요.', 'N', 17),
('care.caregivermypage.done.empty.title',  'care/caregivermypage', '완료 없을 때 — 제목',          '완료된 돌봄이 없습니다', 'N', 18),
('care.caregivermypage.done.empty.desc',   'care/caregivermypage', '완료 없을 때 — 설명',          '돌봄이 끝나면 여기에 기록됩니다.', 'N', 19),

-- ── 구직 공고 (care/jobpost) ──
('care.jobpost.head.title',      'care/jobpost', '맨 위 제목 (새로 올릴 때)',   '구직 공고 올리기', 'N', 1),
('care.jobpost.head.title.edit', 'care/jobpost', '맨 위 제목 (고칠 때)',        '구직 공고 고치기', 'N', 2),
('care.jobpost.head.desc',       'care/jobpost', '맨 위 설명',                  '지금 구하고 계신 조건을 올리시면 보호자 검색에 나옵니다.', 'N', 3),
('care.jobpost.mine.title',      'care/jobpost', '내 공고 — 제목',              '내 공고', 'N', 4),
('care.jobpost.mine.none',       'care/jobpost', '내 공고 — 없을 때',           '아직 올린 공고가 없습니다.', 'N', 5),
('care.jobpost.open.title',      'care/jobpost', '모집 중 공고 있을 때 — 제목', '모집 중인 공고가 있습니다', 'N', 6),
('care.jobpost.open.desc',       'care/jobpost', '모집 중 공고 있을 때 — 설명', '공고는 동시에 1개만 올릴 수 있습니다. 위 공고를 고치거나 마감한 뒤에 새로 올려 주세요.', 'N', 7),
('care.jobpost.term.title',      'care/jobpost', '기간과 형태 — 제목',          '기간과 형태', 'N', 8),
('care.jobpost.term.hint',       'care/jobpost', '기간과 형태 — 힌트',          '기간이 지나면 공고는 자동으로 마감(기간 지남)됩니다. 하루 돌봄은 종료일이 시작일과 같습니다.', 'N', 9),
('care.jobpost.time.title',      'care/jobpost', '요일과 시각 — 제목',          '가능한 요일과 시각', 'N', 10),
('care.jobpost.time.desc',       'care/jobpost', '요일과 시각 — 설명',          '돌보미 등록에 적으신 값이 기본으로 들어갑니다. 이 공고에서만 다르게 하실 수 있습니다.', 'N', 11),
('care.jobpost.time.hint',       'care/jobpost', '요일과 시각 — 힌트',          '끝나는 시각이 시작보다 이르면 자정을 넘은 것으로 봅니다(야간 돌봄). 근무는 최대 23시간 30분까지라 시작과 끝 시각을 같게 할 수 없습니다.', 'N', 12),
('care.jobpost.pay.title',       'care/jobpost', '희망 금액 — 제목',            '희망 금액', 'N', 13),
('care.jobpost.pay.hint',        'care/jobpost', '희망 금액 — 힌트',            '10원 단위로, 최대 1,000,000원까지 적을 수 있습니다.', 'N', 14),
('care.jobpost.profile.title',   'care/jobpost', '프로필 값 — 제목',            '프로필에서 가져오는 값', 'N', 15),
('care.jobpost.profile.desc',    'care/jobpost', '프로필 값 — 설명',            '돌볼 수 있는 대상·할 수 있는 일·활동 지역은 돌보미 프로필의 값을 그대로 씁니다. 바꾸려면 마이페이지에서 프로필을 고쳐 주세요.', 'N', 16),
('care.jobpost.intro.title',     'care/jobpost', '하고 싶은 말 — 제목',         '하고 싶은 말', 'N', 17),
('care.jobpost.foot',            'care/jobpost', '아래쪽 안내',                 '올리시면 바로 검색에 나옵니다. 동시에 올릴 수 있는 공고는 1개입니다.', 'N', 18),

-- ── 돌보미 등록·프로필 고치기 (member/caregiverjoin) ──
('member.caregiverjoin.head.title',      'member/caregiverjoin', '맨 위 제목 (등록할 때)',      '돌보미로 등록하기', 'N', 1),
('member.caregiverjoin.head.title.edit', 'member/caregiverjoin', '맨 위 제목 (고칠 때)',        '프로필 고치기', 'N', 2),
('member.caregiverjoin.head.desc',       'member/caregiverjoin', '맨 위 설명 (등록할 때)',      '등록하시면 보호자가 조건에 맞는 분을 찾을 때 프로필이 추천됩니다.', 'N', 3),
('member.caregiverjoin.head.desc.edit',  'member/caregiverjoin', '맨 위 설명 (고칠 때)',        '가능한 조건과 활동 지역, 희망 금액, 소개를 고칠 수 있습니다. 고치면 추천 결과가 다시 계산됩니다.', 'N', 4),
('member.caregiverjoin.reapply.title',   'member/caregiverjoin', '반려 안내 — 앞부분',          '이전 신청이 반려되었습니다.', 'N', 5),
('member.caregiverjoin.reapply.fix',     'member/caregiverjoin', '반려 안내 — 뒷부분',          '내용을 고쳐 다시 내 주세요.', 'N', 6),
('member.caregiverjoin.basic.title',     'member/caregiverjoin', '기본 정보 — 제목',            '기본 정보', 'N', 7),
('member.caregiverjoin.basic.desc',      'member/caregiverjoin', '기본 정보 — 설명',            '회원 정보에서 가져온 값입니다. 여기서 고칠 수 없습니다.', 'N', 8),
('member.caregiverjoin.target.title',    'member/caregiverjoin', '돌볼 대상 — 제목',            '돌볼 수 있는 대상', 'N', 9),
('member.caregiverjoin.target.desc',     'member/caregiverjoin', '돌볼 대상 — 설명',            '여러 개를 고를 수 있습니다.', 'N', 10),
('member.caregiverjoin.task.title',      'member/caregiverjoin', '할 수 있는 일 — 제목',        '할 수 있는 일', 'N', 11),
('member.caregiverjoin.task.desc',       'member/caregiverjoin', '할 수 있는 일 — 설명',        '보호자가 필요하다고 적은 항목과 비교해서 추천 점수가 매겨집니다.', 'N', 12),
('member.caregiverjoin.time.title',      'member/caregiverjoin', '요일과 시각 — 제목',          '가능한 요일과 시각', 'N', 13),
('member.caregiverjoin.time.desc',       'member/caregiverjoin', '요일과 시각 — 설명',          '보호자 요청과 겹치는 만큼 점수가 올라갑니다. 30분 단위로 고릅니다.', 'N', 14),
('member.caregiverjoin.time.dayhint',    'member/caregiverjoin', '요일과 시각 — 요일 힌트',     '체크한 요일이 월화수목금토일 순서의 비트 문자열로 저장됩니다. 예 : 월·수·금 → 1010100', 'N', 15),
('member.caregiverjoin.time.hint',       'member/caregiverjoin', '요일과 시각 — 시각 힌트',     '끝나는 시각이 시작보다 이르면 자정을 넘은 것으로 봅니다. 예 : 22:00 부터 06:00 까지 = 야간 돌봄. 근무는 최대 23시간 30분까지라 시작과 끝 시각을 같게 할 수 없습니다.', 'N', 16),
('member.caregiverjoin.region.title',    'member/caregiverjoin', '활동 지역 — 제목',            '활동 지역', 'N', 17),
('member.caregiverjoin.region.desc',     'member/caregiverjoin', '활동 지역 — 설명',            '부산광역시 안에서만 고를 수 있습니다. 최대 3개 구·군까지 고를 수 있습니다.', 'N', 18),
('member.caregiverjoin.exp.title',       'member/caregiverjoin', '돌봄 경험 — 제목',            '돌봄 경험', 'N', 19),
('member.caregiverjoin.exp.desc',        'member/caregiverjoin', '돌봄 경험 — 설명',            '겪어 보신 상황을 고르시면 같은 상황의 요청에서 15점까지 더 받습니다. 매칭이 끝날 때마다 자동으로도 쌓입니다.', 'N', 20),
('member.caregiverjoin.cert.title',      'member/caregiverjoin', '자격과 경력 — 제목',          '자격과 경력', 'N', 21),
('member.caregiverjoin.cert.desc',       'member/caregiverjoin', '자격과 경력 — 설명',          '자격증 사본은 관리자만 확인합니다. 다른 회원에게는 보이지 않습니다.', 'N', 22),
('member.caregiverjoin.pay.hint',        'member/caregiverjoin', '희망 금액 — 힌트',            '10원 단위로, 최대 1,000,000원까지 적을 수 있습니다.', 'N', 23),
('member.caregiverjoin.cert.filehint',   'member/caregiverjoin', '자격증 사본 — 파일 안내',     '이미지 또는 PDF · 한 개당 5MB 까지', 'N', 24),
('member.caregiverjoin.cert.fileold',    'member/caregiverjoin', '자격증 사본 — 지난번 사본 있을 때', '지난번에 올린 사본이 있어 새로 올리지 않아도 됩니다', 'N', 25),
('member.caregiverjoin.intro.title',     'member/caregiverjoin', '자기소개 — 제목',             '자기소개', 'N', 26),
('member.caregiverjoin.intro.desc',      'member/caregiverjoin', '자기소개 — 설명',             '보호자가 프로필에서 가장 먼저 읽는 부분입니다.', 'N', 27),
('member.caregiverjoin.photo.hint',      'member/caregiverjoin', '프로필 사진 — 안내',          '넣지 않으시면 이름 첫 글자가 대신 표시됩니다 · 5MB 까지', 'N', 28),
('member.caregiverjoin.agree.title',     'member/caregiverjoin', '동의 — 제목',                 '동의', 'N', 29),
('member.caregiverjoin.foot',            'member/caregiverjoin', '아래쪽 안내 (등록할 때)',     '등록 후 관리자 승인이 완료되면 추천 대상이 됩니다. 언제든 쉬어가기로 바꿀 수 있습니다.', 'N', 30),
('member.caregiverjoin.foot.edit',       'member/caregiverjoin', '아래쪽 안내 (고칠 때)',       '고친 내용은 바로 반영되고, 이 돌보미가 들어 있던 추천 결과가 다시 계산됩니다.', 'N', 31),

-- ── 매칭 대화방 목록 (care/chatlist) ──
('care.chatlist.head.title',       'care/chatlist', '맨 위 제목',                      '매칭 대화방', 'N', 1),
('care.chatlist.head.desc',        'care/chatlist', '맨 위 설명',                      '문의와 제안이 오가는 대화를 모아 봅니다. 매칭이 확정되기 전에는 상대의 이름이 가려져 보입니다.', 'N', 2),
('care.chatlist.empty.ended',      'care/chatlist', '대화 없을 때 — 종료된 채팅',      '종료된 채팅이 없습니다', 'N', 3),
('care.chatlist.empty.unread',     'care/chatlist', '대화 없을 때 — 안 읽은 채팅',     '안 읽은 채팅이 없습니다', 'N', 4),
('care.chatlist.empty.active',     'care/chatlist', '대화 없을 때 — 진행 중',          '진행 중인 대화가 없습니다', 'N', 5),
('care.chatlist.empty.desc.care',  'care/chatlist', '대화 없을 때 — 설명 (돌보미)',    '열린 요청서에서 제안을 보내거나 보호자의 문의를 기다려 보세요.', 'N', 6),
('care.chatlist.empty.desc.guard', 'care/chatlist', '대화 없을 때 — 설명 (보호자)',    '돌보미 프로필에서 문의하거나 요청서의 추천 목록을 확인해 보세요.', 'N', 7),

-- ── 대화방 (care/chat) ──
('care.chat.sub.open',          'care/chat', '위쪽 안내 — 확정된 뒤',        '매칭이 확정되어 실명과 연락처가 공개되었습니다', 'N', 1),
('care.chat.sub.closed',        'care/chat', '위쪽 안내 — 확정 전',          '매칭 확정 전에는 실명과 연락처가 공개되지 않습니다', 'N', 2),
('care.chat.pin.recv.offer',    'care/chat', '제안 박스 — 돌보미 제안 받았을 때',   '돌보미가 제안을 보냈습니다', 'N', 3),
('care.chat.pin.recv.request',  'care/chat', '제안 박스 — 돌봄 요청 받았을 때',     '보호자가 돌봄 요청을 보냈습니다', 'N', 4),
('care.chat.pin.send.offer',    'care/chat', '제안 박스 — 제안 보냈을 때',          '보호자에게 제안을 전송했습니다', 'N', 5),
('care.chat.pin.send.request',  'care/chat', '제안 박스 — 돌봄 요청 보냈을 때',     '돌보미에게 돌봄 요청을 전송했습니다', 'N', 6),
('care.chat.pin.waiting',       'care/chat', '제안 박스 — 기다리는 중',      '상대방의 수락을 기다리고 있습니다', 'N', 7),
('care.chat.tools.offer',       'care/chat', '제안 보내기 버튼 옆 안내',     '기간과 시간당 금액을 정해 보호자에게 제안합니다.', 'N', 8),
('care.chat.why.closed',        'care/chat', '제안 못 보낼 때 — 모집 끝남',  '제안을 받을 수 없는 요청서입니다.', 'N', 9),
('care.chat.why.done',          'care/chat', '제안 못 보낼 때 — 이미 제안',  '이미 제안했거나 연결이 끝난 요청서입니다.', 'N', 10),
('care.chat.why.limit',         'care/chat', '제안 못 보낼 때 — 하루 한도',  '오늘 보낼 수 있는 제안 10건을 모두 보냈습니다.', 'N', 11),
('care.chat.why.status',        'care/chat', '제안 못 보낼 때 — 활동 상태',  '지금은 제안을 보낼 수 없는 상태입니다.', 'N', 12),
('care.chat.why.full',          'care/chat', '제안 못 보낼 때 — 문의 가득',  '이 요청서는 진행 중인 문의가 가득 찼습니다.', 'N', 13),
('care.chat.warn.ended',        'care/chat', '입력창 위 안내 — 종료된 대화', '종료된 대화입니다. 더 이상 메시지를 보낼 수 없습니다.', 'N', 14),
('care.chat.warn.contact',      'care/chat', '입력창 위 안내 — 연락처 금지', '매칭 확정 전에는 전화번호 같은 연락처를 보낼 수 없습니다.', 'N', 15),

-- ── 매칭 상세 (care/matchdetail) ──
('care.matchdetail.head.title',       'care/matchdetail', '맨 위 제목',                      '매칭 상세', 'N', 1),
('care.matchdetail.head.desc.open',   'care/matchdetail', '맨 위 설명 — 확정된 뒤',          '매칭이 확정되어 서로의 실명과 연락처가 공개되었습니다.', 'N', 2),
('care.matchdetail.head.desc.closed', 'care/matchdetail', '맨 위 설명 — 확정 전',            '매칭이 확정되기 전에는 실명과 연락처, 상세 주소가 공개되지 않습니다.', 'N', 3),
('care.matchdetail.askclose',         'care/matchdetail', '공고 마감 묻기',                  '매칭이 확정되었습니다. 모집 중인 구직 공고도 마감할까요?', 'N', 4),
('care.matchdetail.canceled.title',   'care/matchdetail', '취소됨 — 제목',                   '매칭 취소됨', 'N', 5),
('care.matchdetail.canceled.desc',    'care/matchdetail', '취소됨 — 설명',                   '확정된 매칭이 취소되면 신뢰 등급에 반영되며, 재모집은 새 요청서를 작성하셔야 합니다. 상대 정보는 다시 가려집니다.', 'N', 6),
('care.matchdetail.rejected.title',   'care/matchdetail', '거절됨 — 제목',                   '거절된 제안', 'N', 7),
('care.matchdetail.rejected.desc',    'care/matchdetail', '거절됨 — 설명',                   '제안이 거절되어 대화가 종료되었습니다.', 'N', 8),
('care.matchdetail.stopped.title',    'care/matchdetail', '종료됨 — 제목',                   '종료된 대화', 'N', 9),
('care.matchdetail.stopped.desc',     'care/matchdetail', '종료됨 — 설명',                   '다른 돌보미와 매칭이 확정되었거나 요청서가 마감되어 대화가 종료되었습니다.', 'N', 10),
('care.matchdetail.offer.title.offer',   'care/matchdetail', '제안 상태 — 제목 (제안)',      '제안 상태 · 보호자의 수락을 기다리는 중', 'N', 11),
('care.matchdetail.offer.title.request', 'care/matchdetail', '제안 상태 — 제목 (돌봄 요청)', '요청 상태 · 돌보미의 수락을 기다리는 중', 'N', 12),
('care.matchdetail.offer.recv.offer',    'care/matchdetail', '제안 상태 — 받은 제안',        '상대가 보낸 제안입니다. 아래 조건을 확인한 뒤 대화방에서 수락하거나 거절해 주세요.', 'N', 13),
('care.matchdetail.offer.recv.request',  'care/matchdetail', '제안 상태 — 받은 돌봄 요청',   '상대가 보낸 돌봄 요청입니다. 아래 조건을 확인한 뒤 대화방에서 수락하거나 거절해 주세요.', 'N', 14),
('care.matchdetail.offer.send.offer',    'care/matchdetail', '제안 상태 — 보낸 제안',        '내가 보낸 제안입니다. 상대가 수락하면 매칭이 확정됩니다.', 'N', 15),
('care.matchdetail.offer.send.request',  'care/matchdetail', '제안 상태 — 보낸 돌봄 요청',   '내가 보낸 돌봄 요청입니다. 상대가 수락하면 매칭이 확정됩니다.', 'N', 16),
('care.matchdetail.partner.title.care',  'care/matchdetail', '상대 정보 — 제목 (돌보미를 볼 때)', '돌보미 정보', 'N', 17),
('care.matchdetail.partner.title.guard', 'care/matchdetail', '상대 정보 — 제목 (보호자를 볼 때)', '보호자 정보', 'N', 18),
('care.matchdetail.partner.open',     'care/matchdetail', '상대 정보 — 확정된 뒤 안내',      '매칭이 확정되어 실명과 연락처가 공개되었습니다. 이 정보는 이 매칭에만 쓰시고 다른 곳에 옮기지 말아 주세요.', 'N', 19),
('care.matchdetail.partner.closed',   'care/matchdetail', '상대 정보 — 확정 전 안내',        '매칭이 확정되기 전에는 실명과 연락처, 상세 주소가 공개되지 않습니다. 확정되면 이 화면에서 확인할 수 있습니다.', 'N', 20),
('care.matchdetail.terms.acc',        'care/matchdetail', '조건 — 제목 (확정)',              '확정된 조건', 'N', 21),
('care.matchdetail.terms.canceled',   'care/matchdetail', '조건 — 제목 (취소)',              '취소된 매칭의 조건', 'N', 22),
('care.matchdetail.terms.offer',      'care/matchdetail', '조건 — 제목 (제안 중)',           '제안된 조건', 'N', 23),
('care.matchdetail.terms.offered',    'care/matchdetail', '조건 — 제목 (제안했던)',          '제안했던 조건', 'N', 24),
('care.matchdetail.terms.request',    'care/matchdetail', '조건 — 제목 (요청서)',            '요청서 조건', 'N', 25),
('care.matchdetail.review.title',     'care/matchdetail', '후기 — 제목',                     '후기 남기기', 'N', 26),
('care.matchdetail.review.done',      'care/matchdetail', '후기 — 쓰기 전 안내',             '돌봄이 완료되었습니다. 상대방의 평점에 반영되는 솔직한 후기를 남겨주세요.', 'N', 27),
('care.matchdetail.review.canceled',  'care/matchdetail', '후기 — 취소된 매칭',              '취소된 매칭에는 후기를 남길 수 없습니다.', 'N', 28),
('care.matchdetail.review.wait',      'care/matchdetail', '후기 — 보호자, 아직 못 쓸 때',    '돌봄 기간이 끝나고 돌봄 완료를 확인한 뒤에 쓰실 수 있습니다. 후기는 상대방의 평점에 반영됩니다.', 'N', 29),
('care.matchdetail.review.careonly',  'care/matchdetail', '후기 — 돌보미에게 보이는 안내',   '후기는 돌봄을 요청한 보호자만 작성할 수 있습니다. 보호자가 쓴 후기는 내 평점에 반영됩니다.', 'N', 30),
('care.matchdetail.act.title',        'care/matchdetail', '매칭 관리 — 제목',                '이 매칭 관리', 'N', 31),
('care.matchdetail.act.over.head',    'care/matchdetail', '매칭 관리 — 돌봄 기간 끝남 ({d} 자리)', '돌봄 기간({d})이 끝났습니다.', 'N', 32),
('care.matchdetail.act.over.guard',   'care/matchdetail', '매칭 관리 — 끝남 (보호자)',       '돌봄 완료로 바꾸면 후기를 쓸 수 있고, 돌보미의 상황 경험 횟수가 1 올라갑니다.', 'N', 33),
('care.matchdetail.act.over.care',    'care/matchdetail', '매칭 관리 — 끝남 (돌보미)',       '보호자가 돌봄 완료를 확인하면 후기가 남겨집니다.', 'N', 34),
('care.matchdetail.act.over.tail',    'care/matchdetail', '매칭 관리 — 끝남 (마지막 문장)',  '이제 매칭은 취소할 수 없습니다.', 'N', 35),
('care.matchdetail.act.ing',          'care/matchdetail', '매칭 관리 — 진행 중 안내 ({d} 자리)', '돌봄 완료는 돌봄 기간({d})이 끝난 뒤에 보호자가 확인합니다. 그 전에는 매칭 취소만 할 수 있고, 취소하면 신뢰 등급에 반영됩니다.', 'N', 36),
('care.matchdetail.report.title',     'care/matchdetail', '신고 — 제목',                     '문제가 있나요', 'N', 37),
('care.matchdetail.report.note',      'care/matchdetail', '신고 — 안내',                     '신고는 관리자만 확인하며, 상대방에게 알려지지 않습니다.', 'N', 38),
('care.matchdetail.modal.title',      'care/matchdetail', '취소 창 — 제목',                  '매칭 취소', 'N', 39),
('care.matchdetail.modal.desc',       'care/matchdetail', '취소 창 — 안내',                  '확정 후 취소 시 매칭 신뢰 등급이 하향 조정될 수 있습니다. 취소 사유를 반드시 입력해 주세요.', 'N', 40),

-- ── 제안 보내기·수정 (care/offer) ──
('care.offer.head.title',       'care/offer', '맨 위 제목 (보낼 때)',        '제안 보내기', 'N', 1),
('care.offer.head.title.edit',  'care/offer', '맨 위 제목 (고칠 때)',        '제안 수정', 'N', 2),
('care.offer.head.desc',        'care/offer', '맨 위 설명 (보낼 때)',        '보호자에게 가능한 기간과 금액을 제안합니다. 보호자가 수락하면 매칭이 확정되고, 그때부터 실명과 연락처가 공개됩니다.', 'N', 3),
('care.offer.head.desc.edit',   'care/offer', '맨 위 설명 (고칠 때)',        '수락되기 전까지 보낸 제안을 고칠 수 있습니다. 고치면 보호자에게 알림이 가고, 보호자는 바뀐 내용을 확인한 뒤에 수락합니다.', 'N', 4),
('care.offer.sum.title',        'care/offer', '요청서 요약 — 제목',          '이런 요청서입니다', 'N', 5),
('care.offer.sum.addr',         'care/offer', '요청서 요약 — 주소 안내',     '상세 주소는 매칭 확정 뒤에 공개됩니다', 'N', 6),
('care.offer.block.title',      'care/offer', '못 보낼 때 — 제목',           '제안을 보낼 수 없습니다', 'N', 7),
('care.offer.block.closed',     'care/offer', '못 보낼 때 — 모집 끝남',      '이 요청서에는 제안을 보낼 수 없습니다. 모집이 끝났거나 제안 받기를 끈 요청서입니다.', 'N', 8),
('care.offer.block.done',       'care/offer', '못 보낼 때 — 이미 제안',      '이미 제안했거나 연결이 끝난 요청서입니다. 요청서 하나에 제안은 한 번만 보낼 수 있습니다.', 'N', 9),
('care.offer.block.limit',      'care/offer', '못 보낼 때 — 하루 한도',      '오늘 보낼 수 있는 제안 10건을 모두 보냈습니다. 내일 다시 보내 주세요.', 'N', 10),
('care.offer.block.status',     'care/offer', '못 보낼 때 — 활동 상태',      '지금은 제안을 보낼 수 없는 상태입니다. 활동 중이 아니거나 신뢰 등급이 제한입니다.', 'N', 11),
('care.offer.block.full',       'care/offer', '못 보낼 때 — 문의 가득',      '이 요청서는 진행 중인 문의가 가득 찼습니다. 보호자가 정리하면 다시 보낼 수 있습니다.', 'N', 12),
('care.offer.term.title',       'care/offer', '가능한 기간 — 제목',          '가능한 기간', 'N', 13),
('care.offer.term.desc',        'care/offer', '가능한 기간 — 설명',          '돌봄을 시작하고 끝낼 날을 적어 주세요. 요청서의 기간과 달라도 됩니다. 종료일이 지나야 보호자가 돌봄 완료를 확인하고 후기를 남길 수 있습니다.', 'N', 14),
('care.offer.pay.title',        'care/offer', '시간당 금액 — 제목',          '시간당 금액', 'N', 15),
('care.offer.msg.title',        'care/offer', '전할 말 — 제목',              '보호자에게 전할 말', 'N', 16),
('care.offer.foot',             'care/offer', '아래쪽 안내 (보낼 때)',       '요청서 하나에 제안은 한 번만, 하루에 10건까지 보낼 수 있습니다. 보내면 보호자에게 알림이 갑니다.', 'N', 17),
('care.offer.foot.edit',        'care/offer', '아래쪽 안내 (고칠 때)',       '고치면 대화방에 수정 안내가 남고 보호자에게 알림이 갑니다.', 'N', 18),

-- ── 돌봄 요청 보내기 (care/requestsend) ──
('care.requestsend.head.title',  'care/requestsend', '맨 위 제목',                    '돌봄 요청 보내기', 'N', 1),
('care.requestsend.head.desc',   'care/requestsend', '맨 위 설명 ({name} 자리)',      '구직 중인 {name} 돌보미에게 내 요청서로 돌봄을 직접 요청합니다. 돌보미가 수락하면 매칭이 확정됩니다.', 'N', 2),
('care.requestsend.nojob.title', 'care/requestsend', '구직 중 아닐 때 — 제목',        '지금은 구직 중이 아닌 돌보미입니다', 'N', 3),
('care.requestsend.nojob.desc',  'care/requestsend', '구직 중 아닐 때 — 설명',        '돌봄 요청은 모집 중인 구직 공고가 있는 돌보미에게만 보낼 수 있습니다. 대신 문의하기로 먼저 이야기를 나눠 보세요.', 'N', 4),
('care.requestsend.job.title',   'care/requestsend', '구직 공고 — 제목',              '돌보미의 구직 공고', 'N', 5),
('care.requestsend.noreq.title', 'care/requestsend', '내 요청서 없을 때 — 제목',      '모집 중인 내 요청서가 없습니다', 'N', 6),
('care.requestsend.noreq.desc',  'care/requestsend', '내 요청서 없을 때 — 설명',      '돌봄 요청은 요청서로 보냅니다. 요청서를 먼저 쓰시면 조건에 맞는 돌보미를 추천해 드립니다.', 'N', 7),
('care.requestsend.pick.title',  'care/requestsend', '요청서 고르기 — 제목',          '어느 요청서로 보낼까요', 'N', 8),
('care.requestsend.pick.desc',   'care/requestsend', '요청서 고르기 — 설명',          '모집 중인 내 요청서만 고를 수 있습니다. 요청서의 기간과 일정이 그대로 전달됩니다.', 'N', 9),
('care.requestsend.pay.title',   'care/requestsend', '시간당 금액 — 제목',            '시간당 금액', 'N', 10),
('care.requestsend.msg.title',   'care/requestsend', '전할 말 — 제목',                '돌보미에게 전할 말', 'N', 11),
('care.requestsend.foot',        'care/requestsend', '아래쪽 안내',                   '보내면 돌보미에게 알림이 가고, 돌보미가 수락하면 매칭이 확정됩니다. 이름과 연락처는 그때 공개됩니다.', 'N', 12),

-- ── 커뮤니티 게시글 목록 (community/list) ──
('community.list.head.title.tag', 'community/list', '맨 위 제목 (태그 글 모음, {tag} 자리)', '#{tag} 글 모음', 'N', 1),
('community.list.head.title',     'community/list', '맨 위 제목',                           '게시글 목록', 'N', 2),
('community.list.head.desc',      'community/list', '맨 위 설명',                           '같은 상황을 겪은 분들의 글을 찾아보세요.', 'N', 3),
('community.list.sum.noreview',   'community/list', '태그 요약 — 인증 후기 없을 때',        '아직 인증 후기가 없습니다', 'N', 4),
('community.list.notice.count',   'community/list', '공지 모아 보기 — 공지 수 ({n} 자리)',  '공지 {n}건', 'N', 5),

-- ── 커뮤니티 글쓰기 — 공지 체크 칸 (community/write, 관리자에게만 보인다) ──
('community.write.notice.title',  'community/write', '공지 — 제목',                         '공지', 'N', 1),
('community.write.notice.label',  'community/write', '공지 — 체크 칸 글자',                 '공지로 등록', 'N', 2),
('community.write.notice.desc',   'community/write', '공지 — 체크 칸 설명',                 '체크하면 게시글 목록 맨 위에 고정되고, 공지 모아보기에도 나옵니다. 분류는 정보로 정해집니다.', 'N', 3);

-- 확인용 : 화면별 문구 수 (케어 ② 12개 화면 + 글쓰기 공지 칸 · 합계 200)
SELECT page_key AS 화면, count(*) AS 문구수
FROM site_text
WHERE page_key IN ('care/requestlist','care/caregiverlist','care/caregiverprofile','care/caregivermypage',
                   'care/jobpost','member/caregiverjoin','care/chatlist','care/chat',
                   'care/matchdetail','care/offer','care/requestsend','community/list','community/write')
GROUP BY page_key
UNION ALL
SELECT '합계', count(*) FROM site_text
WHERE page_key IN ('care/requestlist','care/caregiverlist','care/caregiverprofile','care/caregivermypage',
                   'care/jobpost','member/caregiverjoin','care/chatlist','care/chat',
                   'care/matchdetail','care/offer','care/requestsend','community/list','community/write');
