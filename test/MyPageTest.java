import careshare.common.*;
import careshare.care.*;
import careshare.community.*;
import careshare.share.*;
import java.sql.*;
import java.util.Vector;

/** 2026-09-28 에 더한 케어 ① 기능을 실제 DB 에서 확인한다.
 *    MemberMgr   saveTarget · saveInterestTag · getOption · updateGu · getApprove
 *    RequestMgr  cancelRequest            RecommendMgr  deleteRecommend · listForProfile
 *    BoardMgr    (새 클래스)               MyPageMgr     (새 클래스)
 *
 *  검사에 쓸 회원·요청서·게시글은 이 프로그램이 직접 만들고 끝나면 지운다.
 *  그래서 시연 데이터(data.sql)와 시험용 데이터 어느 쪽에서 돌려도 된다.
 *  관심 태그 검사에는 tag 표에서 사용 중인 태그 네 개를 골라 쓴다. */
public class MyPageTest {
	static int ok = 0, ng = 0;
	static void check(String what, boolean pass, String detail) {
		System.out.printf("  %s %-46s %s%n", pass ? "통과" : "실패", what, detail);
		if (pass) ok++; else ng++;
	}

	static final String ME    = "tst_mp1";     // 보호자
	static final String OTHER = "tst_mp2";     // 남
	static final String CGV   = "tst_mp3";     // 돌보미 가입만 한 사람

	public static void main(String[] args) throws Exception {
		DBConnectionMgr pool = DBConnectionMgr.getInstance();
		cleanup(pool);

		MemberMgr    mMgr = new MemberMgr();
		RequestMgr   rMgr = new RequestMgr();
		RecommendMgr cMgr = new RecommendMgr();
		BoardMgr     bMgr = new BoardMgr();
		MyPageMgr    pMgr = new MyPageMgr();

		for (String[] u : new String[][] { {ME, "USER", "김보호"}, {OTHER, "USER", "이남남"}, {CGV, "CAREGIVER", "박돌봄"} }) {
			MemberBean b = new MemberBean();
			b.setMemberId(u[0]); b.setPasswd("1234"); b.setMemberType(u[1]); b.setName(u[2]);
			b.setPhone("010-0000-0000"); b.setGu("해운대구");
			mMgr.insertMember(b);
		}

		/* ═══ 1. 돌봄 대상 (MEM-06) ═══ */
		System.out.println("\n[1] 돌봄 대상 저장");
		mMgr.saveTarget(ME, new String[] { "SENIOR", "ETC", "ADMIN" }, "외할머니");
		Vector<MemberOptionBean> t = mMgr.getOption(ME, "TARGET");
		check("정해 둔 코드만 들어감 (ADMIN 은 버림)", t.size() == 2, t.size() + "줄");
		String etc = null;
		for (MemberOptionBean o : t) if ("ETC".equals(o.getCodeValue())) etc = o.getEtcText();
		check("기타 입력 한글이 안 깨짐", "외할머니".equals(etc), "= " + etc);
		mMgr.saveTarget(ME, new String[] { "INFANT" }, null);
		t = mMgr.getOption(ME, "TARGET");
		check("다시 저장하면 옛 값은 지워짐", t.size() == 1 && "INFANT".equals(t.get(0).getCodeValue()), t.size() + "줄");
		mMgr.saveTarget(ME, null, null);
		check("아무것도 안 고르면 전부 지워짐", mMgr.getOption(ME, "TARGET").size() == 0, "");

		/* ═══ 2. 관심 태그 (MYP-08) ═══ */
		System.out.println("\n[2] 관심 태그 저장");
		String[] tg = new String[4];
		for (int i = 0; i < 4; i++)
			tg[i] = text(pool, "select tag_code from tag where use_yn='Y' order by sort_no, tag_code limit " + i + ", 1");
		mMgr.saveInterestTag(ME, new String[] { tg[0], "ZZZ", tg[1], tg[2], tg[3] }, new String[] { tg[1] });
		Vector<MemberOptionBean> g = mMgr.getOption(ME, "INTEREST_TAG");
		check("최대 3개, 없는 태그(ZZZ)는 버림", g.size() == 3, g.size() + "개");
		check("태그 이름을 같이 읽음", g.size() > 0 && g.get(0).getTagName() != null, g.size() > 0 ? g.get(0).getTagName() : "-");
		int alarmOn = 0;
		for (MemberOptionBean o : g) if ("Y".equals(o.getAlarmYn())) alarmOn++;
		check("알림은 고른 것 하나만 Y", alarmOn == 1, "Y " + alarmOn + "개");

		/* ═══ 3. 활동 지역 · 승인 상태 ═══ */
		System.out.println("\n[3] 활동 지역 · 승인 상태");
		mMgr.updateGu(ME, "수영구");
		check("활동 지역 바뀜", "수영구".equals(mMgr.getMember(ME).getGu()), mMgr.getMember(ME).getGu());
		check("보호자는 승인 없음 = APPROVED", "APPROVED".equals(mMgr.getApprove(ME, "USER")[0]), "");
		check("돌보미 등록 전이면 NONE", "NONE".equals(mMgr.getApprove(CGV, "CAREGIVER")[0]), mMgr.getApprove(CGV, "CAREGIVER")[0]);

		/* ═══ 4. 요청서 취소 (MAT-03) ═══ */
		System.out.println("\n[4] 요청서 취소");
		CareRequestBean q = new CareRequestBean();
		q.setMemberId(ME); q.setTargetType("SENIOR"); q.setGu("해운대구"); q.setCareType("REGULAR");
		q.setStartDate("2030-01-01"); q.setDayBit("1010100"); q.setStartTime("09:00"); q.setEndTime("13:00");
		q.setPayNego("N"); q.setSituation("취소 검사"); q.setOfferYn("Y");
		rMgr.insertRequest(q);
		int no = q.getRequestNo();
		cMgr.makeRecommend(no);
		exec(pool, "insert into care_link (request_no, caregiver_id, started_by, status) "
		         + "select " + no + ", member_id, 'USER', 'CHAT' from caregiver limit 1");

		rMgr.cancelRequest(no, OTHER, "남이 취소");
		check("남의 요청서는 취소 안 됨", "RECRUIT".equals(rMgr.getRequest(no).getStatus()), rMgr.getRequest(no).getStatus());
		rMgr.cancelRequest(no, ME, "일정 바뀜");
		CareRequestBean c = rMgr.getRequest(no);
		check("본인은 취소됨 + 사유 한글", "CANCELED".equals(c.getStatus()) && "일정 바뀜".equals(c.getCancelReason()),
		      c.getStatus() + " / " + c.getCancelReason());
		check("진행 중이던 문의도 닫힘", count(pool, "select count(*) from care_link where request_no=" + no + " and status!='CLOSED'") == 0, "");
		cMgr.deleteRecommend(no);
		check("추천 결과 지워짐", cMgr.countRecommend(no) == 0, "");

		/* ═══ 5. 게시글 (BoardMgr) ═══ */
		System.out.println("\n[5] 게시글");
		exec(pool, "insert into board (member_id, category, title, content, status) values ('" + ME + "', 'QUESTION', '밤에 잠을 안 주무세요', '내용', 'NORMAL')");
		int bno = count(pool, "select max(board_no) from board where member_id='" + ME + "'");
		exec(pool, "insert into board_tag values (" + bno + ", '" + tg[1] + "')");
		exec(pool, "insert into board (member_id, category, title, content, status) values ('" + ME + "', 'STORY', '가려진 글', '내용', 'HIDDEN')");
		int hno = count(pool, "select max(board_no) from board where member_id='" + ME + "'");

		Vector<BoardBean> my = bMgr.listByMember(ME);
		check("내 글은 가려진 것까지 2개", my.size() == 2, my.size() + "개");
		BoardBean first = null;
		for (BoardBean b : my) if (b.getBoardNo() == bno) first = b;
		check("제목 한글이 안 깨짐", first != null && "밤에 잠을 안 주무세요".equals(first.getTitle()), first == null ? "-" : first.getTitle());
		check("작성자 이름 가림", first != null && "김○○".equals(first.getWriterName()), first == null ? "-" : first.getWriterName());
		check("태그 이름을 같이 읽음", first != null && first.getTagNames() != null, first == null ? "-" : first.getTagNames());
		boolean hiddenShown = false;
		for (BoardBean b : bMgr.listRecent(50)) if (b.getBoardNo() == hno) hiddenShown = true;
		check("가려진 글은 최근 글에 안 나옴", !hiddenShown, "");
		boolean fit = false;
		for (BoardBean b : bMgr.listForMember(ME, 50)) if (b.getBoardNo() == bno) fit = true;
		check("관심 태그가 붙은 글이 맞춤 글에 나옴", fit, "");
		boolean waiting = false;
		for (BoardBean b : bMgr.listNoAnswer(500)) if (b.getBoardNo() == bno) waiting = true;
		check("채택 없는 질문은 답변 기다리는 글에 나옴", waiting, "");
		int[] act = bMgr.getActivity(ME);
		check("내 활동 — 쓴 글 2", act[0] == 2, "글 " + act[0] + " · 답변 " + act[1]);
		check("분류별 글 수 읽힘", bMgr.countCategory("QUESTION") > 0, bMgr.countCategory("QUESTION") + "개");

		/* ═══ 6. 마이페이지 (MyPageMgr) ═══ */
		System.out.println("\n[6] 마이페이지");
		check("대여 내역 없음", pMgr.listRental(ME).size() == 0, "");
		check("매칭 내역 1건 (취소로 닫힌 문의)", pMgr.listMatch(ME).size() == 1, pMgr.listMatch(ME).size() + "건");
		check("매칭 전 돌보미 이름은 가림", pMgr.listMatch(ME).get(0).getCaregiverName().contains("○"),
		      pMgr.listMatch(ME).get(0).getCaregiverName());
		int[] tr = pMgr.getTrustCount(ME);
		check("신뢰 등급 근거 숫자 네 개", tr.length == 4 && tr[0] == 0 && tr[2] == 0, tr[0] + "," + tr[1] + "," + tr[2] + "," + tr[3]);
		exec(pool, "insert into return_alert (product_no, member_id, done_yn) select product_no, '" + ME + "', 'N' from product limit 1");
		int ano = count(pool, "select max(alert_no) from return_alert where member_id='" + ME + "'");
		if (ano > 0) {
			check("알림 신청 목록에 나옴", pMgr.listAlert(ME).size() == 1, "");
			pMgr.deleteAlert(ano, OTHER);
			check("남이 내 알림 신청을 못 지움", pMgr.listAlert(ME).size() == 1, "");
			pMgr.deleteAlert(ano, ME);
			check("본인은 취소됨", pMgr.listAlert(ME).size() == 0, "");
		} else {
			System.out.println("  건너뜀 알림 신청 — product 가 비어 있음");
		}

		/* ═══ 7. 맞춤 돌보미 (MAT-15) ═══ */
		System.out.println("\n[7] 맞춤 돌보미");
		mMgr.updateGu(ME, "해운대구");
		mMgr.saveTarget(ME, new String[] { "SENIOR" }, null);
		Vector<RecommendBean> fitCgv = cMgr.listForProfile(ME, 20);
		boolean allOk = true;
		for (RecommendBean b : fitCgv) {
			int n = count(pool, "select count(*) from caregiver_option where member_id='" + b.getCaregiverId()
			                  + "' and ((kind='REGION' and code_value='해운대구') or (kind='TARGET' and code_value='SENIOR'))");
			if (n < 2) allOk = false;
		}
		check("나온 돌보미는 전부 해운대구·어르신 가능", allOk, fitCgv.size() + "명");

		/* ═══ 8. 커넥션이 새지 않는지 — 200번 ═══ */
		System.out.println("\n[8] 200번 불러도 멈추지 않는지");
		long st = System.currentTimeMillis();
		for (int i = 0; i < 200; i++) {
			mMgr.getOption(ME, "TARGET");  mMgr.getApprove(CGV, "CAREGIVER");
			bMgr.listHot(3);  bMgr.listForMember(ME, 3);  bMgr.getActivity(ME);  bMgr.listTopAnswerer(7, 3);
			pMgr.listRental(ME);  pMgr.listMatch(ME);  pMgr.listAlert(ME);  pMgr.getTrustCount(ME);
			cMgr.listForProfile(ME, 3);
		}
		check("2,200번 호출 끝까지 돎", true, (System.currentTimeMillis() - st) + "ms");

		cleanup(pool);
		System.out.printf("%n결과 : 통과 %d · 실패 %d%n", ok, ng);
		System.exit(ng == 0 ? 0 : 1);
	}

	/* 검사용 자료를 지운다. 외래키 순서대로 지운다. */
	static void cleanup(DBConnectionMgr pool) throws Exception {
		String in = "('" + ME + "','" + OTHER + "','" + CGV + "')";
		exec(pool, "delete from board_tag where board_no in (select board_no from board where member_id in " + in + ")");
		exec(pool, "delete from board where member_id in " + in);
		exec(pool, "delete from return_alert where member_id in " + in);
		exec(pool, "delete from care_link where request_no in (select request_no from care_request where member_id in " + in + ")");
		exec(pool, "delete from recommend where request_no in (select request_no from care_request where member_id in " + in + ")");
		exec(pool, "delete from request_option where request_no in (select request_no from care_request where member_id in " + in + ")");
		exec(pool, "delete from care_request where member_id in " + in);
		exec(pool, "delete from member_option where member_id in " + in);
		exec(pool, "delete from member where member_id in " + in);
	}

	static void exec(DBConnectionMgr pool, String sql) throws Exception {
		Connection con = pool.getConnection();
		Statement s = con.createStatement();
		s.executeUpdate(sql);
		pool.freeConnection(con, s);
	}

	static String text(DBConnectionMgr pool, String sql) throws Exception {
		Connection con = pool.getConnection();
		Statement s = con.createStatement();
		ResultSet rs = s.executeQuery(sql);
		String v = rs.next() ? rs.getString(1) : null;
		pool.freeConnection(con, s, rs);
		return v;
	}

	static int count(DBConnectionMgr pool, String sql) throws Exception {
		Connection con = pool.getConnection();
		Statement s = con.createStatement();
		ResultSet rs = s.executeQuery(sql);
		int n = rs.next() ? rs.getInt(1) : 0;
		pool.freeConnection(con, s, rs);
		return n;
	}
}
