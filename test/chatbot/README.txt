챗봇 검색 평가 도구
====================

무엇을 하나
  질문 목록을 챗봇의 "안내 찾기" 단계에 넣어 보고, 맞는 안내를 찾았는지 / 없는 질문을 걸러냈는지를 센다.
  (모델이 답 문장을 고르는 단계는 보지 않는다. 안내를 못 찾으면 그 뒤가 의미가 없기 때문이다.)

파일
  eval_dev.txt    개발용 질문  — 기준값(유사도 하한선 등)을 맞추는 데 쓴다
  eval_test.txt   (1차) 최종 시험용 질문 — 이미 한 번 썼다. 쪼개기 전 구조 기준이라 기록용.
  eval_test2.txt  (2차) 최종 시험용 질문 — 이미 한 번 썼다. 안내를 쪼갠 뒤 구조 기준.
                  ★ 이 질문의 결과를 보고 설정이나 안내서를 고치면 더 이상 시험용이 아니다.
                    고쳤다면 새 시험용 질문 파일을 따로 만들어 쓴다.
  ChatbotEval.java  평가 프로그램

줄 형식 (질문 파일)
  질문 | 계정 | 정답 안내 제목
    계정      : -(로그인 전) / USER / CAREGIVER / AGENCY / ADMIN
    정답 안내 : guide/*.md 의 '## 제목' 그대로. 안내서에 없는 질문이면 NONE

준비
  1) Ollama 가 켜져 있고 bge-m3, qwen2.5:3b 가 있어야 한다 (ollama list)
  2) 프로젝트 맨 위 폴더(careshare)에서 실행한다

컴파일 (한 번)
  javac -encoding UTF-8 --release 17 -cp "<톰캣>/lib/servlet-api.jar" -d build/chatbot-eval src/main/java/careshare/chatbot/*.java
  javac -encoding UTF-8 -cp build/chatbot-eval -d build/chatbot-eval test/chatbot/ChatbotEval.java

실행 (Windows 는 클래스 경로 구분이 ; 이다)
  java -Dfile.encoding=UTF-8 -cp build/chatbot-eval ChatbotEval compare test/chatbot/eval_dev.txt doc=answer_kw
      키워드 / 의미 / 혼합 세 방식을 한 표로 비교한다. 맨 뒤에 detail 을 붙이면 틀린 질문을 모두 보여 준다.
  java ... ChatbotEval tune    test/chatbot/eval_dev.txt doc=answer_kw
      기준값을 바꿔 가며 가장 좋은 값을 찾는다 (개발용 질문으로만!)
  java ... ChatbotEval recall  test/chatbot/eval_dev.txt doc=answer_kw rolebonus=0.02
      정답이 상위 1·2·3·5개 후보 안에 있는 비율 (후보를 다시 고르는 단계를 넣으면 최대 얼마나 오르는지 본다)
  java ... ChatbotEval run     test/chatbot/eval_test.txt mode=embedding minsim=0.58 doc=answer_kw rolebonus=0.02 detail
      정한 기준값으로 최종 시험

옵션  mode= minsim= minfused= kwweight= minkw= rolebonus= doc=answer|answer_kw|title detail

결과 기록
  [1차 — 안내 37조각, 키워드 위주 구조]
    개발용 59문항 : 키워드 45.8% / 의미(설명만) 83.1%  ← 기준값을 이 질문에 맞췄으므로 과대평가
    시험용 59문항 (eval_test.txt, 한 번만) : 키워드 57.6% / 의미 67.8%
  [2차 — 안내를 51조각(한 주제씩)으로 쪼개고 질문 예시 279개를 더함, 2026-10-07]
    개발용 59문항 : 설명만 83.1% / 예시만 91.5% / 둘 다 91.5%  ← 예시를 개발용 질문을 본 뒤에 썼고 기준값도 맞췄으므로 과대평가
    시험용 2 69문항 (eval_test2.txt, 한 번만) : 키워드 62.3% / 의미(둘 다, minsim 0.70, rolebonus 0.04) 84.1%
        안내 있음 48/56 (엉뚱한 안내 6, 못 찾음 2) / 안내 없음 10/13
  ※ eval_test.txt 의 정답 제목은 쪼개기 전 구조 기준이라 지금 안내서와는 맞지 않는다 (기록용으로만 남긴다).
  ※ eval_test.txt, eval_test2.txt 는 결과를 봤으므로 더 이상 새로 시험한 값으로 쓸 수 없다. 설정이나 안내서를 고쳤다면 새 시험용 질문을 만든다.
  ※ 안내서의 질문 예시에는 처음에 드린 수동 시험 질문 35개를 넣었다 (실제 사용자가 할 질문이라서). 평가 질문 파일과 똑같은 예시는 없다
     (leak 점검: 글자 두 개 단위 유사도 0.44 이하까지만 남김 — 같은 주제 단어가 겹치는 정도).

남은 약점 (시험용 2의 틀린 11개를 분석한 것 — 이 분석으로 설정을 고치면 시험용이 아니게 되니 다음 개선은 새 질문으로 잴 것)
  · 비슷한 안내끼리 헷갈림 : 올리기/고치기(구직 공고), 로그아웃/탈퇴, 용품 찾기/대여 신청
  · 안내 없는 질문을 거르는 기준이 유사도 하나뿐이라, 요금·월급·대여료 같은 '가격 질문'이 가까운 안내로 붙음 (예 휠체어 대여료 → 용품 찾기)

주의
  - 질문 59개짜리 시험에서 질문 1개는 1.7%p 다. 몇 점 차이는 우연일 수 있다.
  - 질문은 안내서를 쓴 사람이 같이 썼다는 한계가 있다. 실제 사용자 질문이 모이면 계속 더해 간다.
