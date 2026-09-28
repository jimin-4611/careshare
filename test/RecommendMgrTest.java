import careshare.care.*;
import java.sql.*;
import java.util.Vector;

/** RecommendMgr 가 실제 DB 에서 점수를 맞게 내는지 확인한다.
 *  기대값은 배점표대로 손으로 계산한 값이다. */
public class RecommendMgrTest {
	static int ok = 0, ng = 0;
	static void check(String what, boolean pass, String detail) {
		System.out.printf("  %s %-44s %s%n", pass ? "통과" : "실패", what, detail);
		if (pass) ok++; else ng++;
	}

	public static void main(String[] args) throws Exception {
		RecommendMgr mgr = new RecommendMgr();

		/* ═══ 요청서 1 : 월수금 09:00~14:00 ═══
		   bbb 월수금 09~18 → 요일 3/3, 시간 300/300 → 일정 1.0 → 30
		        업무 4/4 → 25 · 경험 T1,T2 모두 → 15
		        평점 4.9/5=0.98 → 14.7 · 신뢰 (1.0+0.94)/2=0.97 → 14.55
		        합계 반올림 = 99
		   ccc 월화 09~14 → 요일 1/3=0.333, 시간 1.0 → 일정 0.333 → 10
		        업무 2/4=0.5 → 12.5 · 경험 1/2=0.5 → 7.5
		        평점 4.0/5=0.8 → 12 · 신뢰 (0.7+0.8)/2=0.75 → 11.25
		        합계 = 53.25 → 53
		   ddd 월~금 22~06 → 시간 안 겹침 → 일정 0 → 0
		        업무 4/4 → 25 · 경험 1/2 → 7.5
		        평점 후기0이라 3.0/5=0.6 → 9 · 신뢰 (0.7+0.6)/2=0.65 → 9.75
		        합계 = 51.25 → 51
		   eee 수영구 → 제외 · fff LIMITED → 제외 · ggg 미승인 → 제외          */
		System.out.println("\n[요청서 1] 월수금 09:00~14:00 — 주간 돌봄");
		mgr.makeRecommend(1);
		Vector<RecommendBean> r1 = mgr.getRecommend(1);
		check("bbb 한 명만 나옴 (일정 기준 미달 전부 제외)", r1.size() == 1, r1.size() + "명");
		check("1등이 bbb", r1.size()>0 && "bbb".equals(r1.get(0).getCaregiverId()),
		      r1.size()>0 ? r1.get(0).getCaregiverId() : "-");
		check("bbb 점수 99", score(r1,"bbb") == 99, "= " + score(r1,"bbb"));
		check("ccc(요일 1/3=33%) 제외됨", score(r1,"ccc") < 0, "제외됨");
		check("ddd(주간과 시간 0%) 제외됨", score(r1,"ddd") < 0, "제외됨");
		check("eee(수영구) 제외됨",  score(r1,"eee") < 0, "없음");
		check("fff(LIMITED) 제외됨", score(r1,"fff") < 0, "없음");
		check("ggg(미승인) 제외됨",  score(r1,"ggg") < 0, "없음");
		for (RecommendBean b : r1)
			System.out.printf("       %s %3d점  %s%n", b.getCaregiverId(), b.getScore(), b.getReason());

		/* ═══ 요청서 2 : 월~금 22:00~06:00 — 자정을 넘는 야간 ═══
		   ddd 월~금 22~06 → 요일 5/5, 시간 480/480 → 일정 1.0 → 30
		        업무 4/4 → 25 · 경험 T2 1/1 → 15
		        평점 3.0/5=0.6 → 9 · 신뢰 (0.7+0.6)/2=0.65 → 9.75
		        합계 = 88.75 → 89
		   bbb 월수금 09~18 → 요일 3/5=0.6, 시간 0 → 일정 0 → 0             */
		System.out.println("\n[요청서 2] 월~금 22:00~06:00 — 자정을 넘는 야간 돌봄");
		mgr.makeRecommend(2);
		Vector<RecommendBean> r2 = mgr.getRecommend(2);
		check("야간 돌보미 ddd 가 1등", r2.size()>0 && "ddd".equals(r2.get(0).getCaregiverId()),
		      r2.size()>0 ? r2.get(0).getCaregiverId() : "-");
		check("ddd 점수 89 (시간 100% 겹침)", score(r2,"ddd") == 89, "= " + score(r2,"ddd"));


		/* ★ 여기서 문제가 드러난다.
		   bbb 는 09~18 만 가능해서 야간 요청과 한 분도 안 겹치는데,
		   나머지 항목 점수가 높아서 69점으로 2등에 올라온다.
		   보호자는 "이 사람은 시간이 아예 안 맞는다"는 것을 모른 채 문의하게 된다. */
		check("시간 0% 겹치는 bbb 가 빠짐", score(r2,"bbb") < 0, "제외됨");
		check("시간 0% 겹치는 ccc 도 빠짐", score(r2,"ccc") < 0, "제외됨");
		check("야간 요청에는 ddd 한 명만 남음", r2.size() == 1, r2.size() + "명");
		for (RecommendBean b : r2)
			System.out.printf("       %s %3d점  %s%n", b.getCaregiverId(), b.getScore(), b.getReason());

		/* ═══ 요청서 3 : 22:00~02:00 (240분) ═══
		   ddd 22~06 → 요청 240분이 전부 들어감 → 시간 1.0 → 일정 1.0 → 89  */
		System.out.println("\n[요청서 3] 월~금 22:00~02:00 — 돌보미 근무시간 안에 들어가는 경우");
		mgr.makeRecommend(3);
		check("ddd 시간 100% → 89점", score(mgr.getRecommend(3),"ddd") == 89,
		      "= " + score(mgr.getRecommend(3),"ddd"));

		/* ═══ 요청서 4 : 20:00~00:00 (240분) ═══
		   ddd 22~06 → 겹침은 22:00~00:00 = 120분 → 120/240 = 0.5
		        일정 0.5 → 15 · 업무 25 · 경험 15 · 평점 9 · 신뢰 9.75
		        합계 = 73.75 → 74                                          */
		System.out.println("\n[요청서 4] 월~금 20:00~00:00 — 절반만 겹치는 경우");
		mgr.makeRecommend(4);
		check("ddd 시간 절반만 겹침 → 74점", score(mgr.getRecommend(4),"ddd") == 74,
		      "= " + score(mgr.getRecommend(4),"ddd"));

		/* ═══ 다시 계산해도 중복 저장되지 않는지 ═══ */
		System.out.println("\n[다시 계산] 요청서를 고치면 추천이 새로 만들어진다");
		mgr.makeRecommend(1);
		mgr.makeRecommend(1);
		check("세 번 계산해도 1줄 (중복 안 쌓임)", mgr.getRecommend(1).size() == 1,
		      mgr.getRecommend(1).size() + "줄");

		/* ═══ 기준 경계 확인 ═══ */
		System.out.println("\n[경계] 시각 겹침이 딱 50% 일 때와 그보다 낮을 때");
		mgr.makeRecommend(5);
		check("겹침 50% 는 통과", score(mgr.getRecommend(5),"ddd") > 0,
		      score(mgr.getRecommend(5),"ddd") + "점");
		mgr.makeRecommend(6);
		check("시각 겹침 40% 는 제외", score(mgr.getRecommend(6),"ddd") < 0, "제외됨");

		System.out.println("\n[경계] 요일 겹침이 딱 50% 일 때와 그보다 낮을 때");
		mgr.makeRecommend(7);
		check("요일 2/4 = 50% 는 통과", score(mgr.getRecommend(7),"ccc") > 0,
		      score(mgr.getRecommend(7),"ccc") + "점");
		mgr.makeRecommend(8);
		check("요일 2/5 = 40% 는 제외", score(mgr.getRecommend(8),"ccc") < 0, "제외됨");

		System.out.printf("%n════ 통과 %d · 실패 %d ════%n", ok, ng);
		if (ng > 0) System.exit(1);
	}

	static int score(Vector<RecommendBean> v, String id) {
		for (RecommendBean b : v) if (id.equals(b.getCaregiverId())) return b.getScore();
		return -1;
	}
}
