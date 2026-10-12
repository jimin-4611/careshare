-- ════════════════════════════════════════════════════════════
--  케어쉐어 — 커뮤니티 "답변" 문구를 "댓글" 로 맞춘다 (10월 12일)   담당 : 케어 ① (팀장)
--
--  화면에서는 답변과 댓글을 "댓글" 하나로 보여 주는데, 화면 문구(site_text) 여섯 줄에 "답변" 이 남아 있었다.
--  ★ 표 구조는 바꾸지 않는다. 문구 내용만 바꾼다. table.sql 에도 같은 내용으로 고쳐 두었다.
--  ★ 관리자가 이미 다른 말로 고친 문구는 건드리지 않는다 (예전 문구 그대로일 때만 바꾼다).
--  ★ 두 번 돌려도 괜찮다.
--  ★ 기관 질문(기관 상세의 질문과 답변)은 실제로 기관이 답변하는 것이라 그대로 둔다.
-- ════════════════════════════════════════════════════════════
USE careshare;

UPDATE site_text SET content = '댓글을 기다리는 질문이 없습니다.' WHERE text_key = 'main.qna.none' AND content = '답변을 기다리는 질문이 없습니다.';
UPDATE site_text SET content = '궁금한 내용을 질문하고 다른 이용자의 댓글로 도움을 받아보세요.' WHERE text_key = 'main.cmu.qna.desc' AND content = '궁금한 내용을 질문하고 다른 이용자의 답변을 받아보세요.';
UPDATE site_text SET content = '댓글을 기다리는 질문' WHERE text_key = 'community.home.noans.title' AND content = '답변을 기다리는 질문';
UPDATE site_text SET content = '이번 주 질문에 댓글을 많이 다신 분' WHERE text_key = 'community.home.rank.title' AND content = '이번 주 답변을 많이 하신 분';
UPDATE site_text SET content = '이번 주에는 아직 질문에 달린 댓글이 없습니다.' WHERE text_key = 'community.home.rank.none' AND content = '이번 주에는 아직 답변이 없습니다.';
UPDATE site_text SET content = '아직 질문에 쓰신 댓글이 없습니다.' WHERE text_key = 'mypage.answer.none' AND content = '아직 쓰신 답변이 없습니다.';

-- ════════ 확인 (여섯 줄 모두 "댓글" 이 들어간 문구로 보여야 한다) ════════
SELECT text_key 문구이름, content 내용 FROM site_text
 WHERE text_key IN ('main.qna.none','main.cmu.qna.desc','community.home.noans.title',
                    'community.home.rank.title','community.home.rank.none','mypage.answer.none')
 ORDER BY 1;
