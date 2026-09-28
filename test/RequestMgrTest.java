import careshare.care.*;
import java.util.Vector;

public class RequestMgrTest {
	static int ok = 0, ng = 0;
	static void check(String what, boolean pass, String d) {
		System.out.printf("  %s %-42s %s%n", pass ? "통과" : "실패", what, d);
		if (pass) ok++; else ng++;
	}

	public static void main(String[] a) throws Exception {
		RequestMgr   mgr = new RequestMgr();
		RecommendMgr rec = new RecommendMgr();

		System.out.println("\n[1] 요청서 저장 — 번호를 돌려받는지");
		CareRequestBean b = new CareRequestBean();
		b.setMemberId("aaa");      b.setTargetType("SENIOR");
		b.setAgeRange("70대");      b.setTargetGender("F");
		b.setMobility("HELP");     b.setGu("해운대구");  b.setDong("좌동");
		b.setCareType("REGULAR");  b.setStartDate("2026-10-01"); b.setEndDate("2026-12-31");
		b.setDayBit("1010100");    b.setStartTime("09:00:00");   b.setEndTime("14:00:00");
		b.setPay(15000);           b.setPayNego("Y");
		b.setSituation("퇴원 후 회복 중인 어머니를 돌봐 주실 분을 찾습니다. 걷기 힘들어하세요.");
		b.setOfferYn("Y");
		mgr.insertRequest(b);
		check("번호가 bean 에 담김", b.getRequestNo() > 0, "request_no = " + b.getRequestNo());
		int no = b.getRequestNo();

		System.out.println("\n[2] 선택 항목 저장");
		mgr.insertOption(no, "HELP",      new String[]{"MEAL","HOSPITAL","MED","TALK"});
		mgr.insertOption(no, "SITUATION", new String[]{"T1","T2"});
		check("필요한 도움 4개",  mgr.getOption(no,"HELP").size() == 4,      mgr.getOption(no,"HELP").toString());
		check("상황 태그 2개",   mgr.getOption(no,"SITUATION").size() == 2, mgr.getOption(no,"SITUATION").toString());

		System.out.println("\n[3] 다시 읽기 — 한글과 값이 그대로인지");
		CareRequestBean g = mgr.getRequest(no);
		check("조회됨",            g != null, g == null ? "null" : "ok");
		check("한글 상황 설명 보존", g.getSituation().contains("퇴원 후 회복"), g.getSituation().substring(0,18) + "...");
		check("동 이름 한글",       "좌동".equals(g.getDong()), g.getDong());
		check("요일 비트 그대로",    "1010100".equals(g.getDayBit()), g.getDayBit());
		check("시각 그대로",        g.getStartTime().startsWith("09:00"), g.getStartTime() + "~" + g.getEndTime());
		check("기본 상태 RECRUIT",  "RECRUIT".equals(g.getStatus()), g.getStatus());
		check("금액",              g.getPay() == 15000, g.getPay() + "원");

		System.out.println("\n[4] 저장한 요청서로 바로 추천이 돌아가는지");
		rec.makeRecommend(no);
		Vector<RecommendBean> r = rec.getRecommend(no);
		check("추천이 나옴", r.size() > 0, r.size() + "명");
		for (int i = 0; i < r.size() && i < 3; i++)
			System.out.printf("       %s %3d점  %s%n",
				r.get(i).getCaregiverId(), r.get(i).getScore(), r.get(i).getReason());

		System.out.println("\n[5] 요청서를 고치면 추천이 다시 계산되는지");
		int before = r.size();
		g.setStartTime("22:00:00"); g.setEndTime("06:00:00");   // 주간 → 야간으로 바꾼다
		mgr.updateRequest(g);
		rec.makeRecommend(no);
		Vector<RecommendBean> r2 = rec.getRecommend(no);
		check("야간으로 바꾸니 추천 대상이 달라짐",
		      !sameIds(r, r2), before + "명 → " + r2.size() + "명 (사람이 바뀜)");

		System.out.println("\n[6] 남의 요청서는 못 고치는지");
		CareRequestBean stolen = mgr.getRequest(no);
		stolen.setMemberId("bbb");                 // 다른 사람인 척
		stolen.setDong("해킹된동");
		mgr.updateRequest(stolen);
		check("아이디가 다르면 안 바뀜", !"해킹된동".equals(mgr.getRequest(no).getDong()),
		      mgr.getRequest(no).getDong());

		System.out.println("\n[7] 선택 항목 고치기 — 지우고 다시 넣기");
		mgr.deleteOption(no, "HELP");
		mgr.insertOption(no, "HELP", new String[]{"NIGHT","MED"});
		check("도움 항목이 2개로 바뀜", mgr.getOption(no,"HELP").size() == 2, mgr.getOption(no,"HELP").toString());

		System.out.println("\n[8] 내 요청서 목록");
		check("내 요청서가 보임", mgr.listByMember("aaa", null).size() > 0,
		      mgr.listByMember("aaa", null).size() + "건");
		check("모집 중만 거르기", mgr.listByMember("aaa","RECRUIT").size() > 0,
		      mgr.listByMember("aaa","RECRUIT").size() + "건");
		check("남의 요청서는 안 보임", mgr.listByMember("zzz", null).size() == 0, "0건");

		System.out.println("\n[9] 돌보미가 보는 열린 요청서");
		check("지역으로 거르기",   mgr.listOpen("해운대구", null, null).size() > 0,
		      mgr.listOpen("해운대구", null, null).size() + "건");
		check("대상으로 거르기",   mgr.listOpen(null, "SENIOR", null).size() > 0,
		      mgr.listOpen(null, "SENIOR", null).size() + "건");
		check("상황 태그로 거르기", mgr.listOpen(null, null, "T1").size() > 0,
		      mgr.listOpen(null, null, "T1").size() + "건");
		check("조건 3개 함께",     mgr.listOpen("해운대구","SENIOR","T1").size() > 0,
		      mgr.listOpen("해운대구","SENIOR","T1").size() + "건");
		check("없는 구는 0건",     mgr.listOpen("서울시", null, null).size() == 0, "0건");

		System.out.println("\n[10] 상태 바꾸기");
		mgr.updateStatus(no, "MATCHED");
		check("MATCHED 로 바뀜", "MATCHED".equals(mgr.getRequest(no).getStatus()),
		      mgr.getRequest(no).getStatus());
		check("매칭된 건 열린 목록에서 빠짐",
		      !hasNo(mgr.listOpen(null,null,null), no), "빠짐");

		System.out.println("\n[11] 커넥션 반납 — 200번 불러도 되는지");
		boolean leak = false;
		try { for (int i = 0; i < 200; i++) mgr.getRequest(no); } catch (Exception e2) { leak = true; }
		check("200회 호출 후에도 정상", !leak && mgr.getRequest(no) != null, "");

		System.out.printf("%n════ 통과 %d · 실패 %d ════%n", ok, ng);
		if (ng > 0) System.exit(1);
	}

	static boolean sameIds(Vector<RecommendBean> a, Vector<RecommendBean> b) {
		if (a.size() != b.size()) return false;
		for (int i = 0; i < a.size(); i++)
			if (!a.get(i).getCaregiverId().equals(b.get(i).getCaregiverId())) return false;
		return true;
	}
	static boolean hasNo(Vector<CareRequestBean> v, int no) {
		for (CareRequestBean x : v) if (x.getRequestNo() == no) return true;
		return false;
	}
}
