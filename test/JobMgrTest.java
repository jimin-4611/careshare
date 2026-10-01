import careshare.common.*;
import careshare.care.*;
import java.sql.*;
import java.util.Vector;

/** 케어 ② 가 더한 기능을 실제 DB 에서 확인한다.
 *    JobMgr       insertPost · updatePost · closePost · countOpen · listByCaregiver · expireOld
 *    CaregiverMgr insertCaregiver · reapplyCaregiver · listSearch · countList · listLink ·
 *                 listRecalcRequestNo · hasFile · getSavedName
 *    RequestMgr   listOpenSearch · countOpenSearch
 *    ChatMgr      checkInquiry · insertLink · getLinkNo
 *
 *  검사에 쓸 회원·요청서는 이 프로그램이 직접 만들고 끝나면 지운다.
 *  결과에 한글이 들어가는 항목은 넣었다가 다시 읽어 비교한다. */
public class JobMgrTest {
	static int ok = 0, ng = 0;
	static void check(String what, boolean pass, String detail) {
		System.out.printf("  %s %-46s %s%n", pass ? "통과" : "실패", what, detail);
		if (pass) ok++; else ng++;
	}

	static final String CGV  = "tst_jb1";     // 돌보미
	static final String USER = "tst_jb2";     // 보호자
	static final String OTH  = "tst_jb3";     // 남의 돌보미

	public static void main(String[] args) throws Exception {
		DBConnectionMgr pool = DBConnectionMgr.getInstance();
		cleanup(pool);

		MemberMgr    mMgr = new MemberMgr();
		CaregiverMgr cMgr = new CaregiverMgr();
		JobMgr       jMgr = new JobMgr();
		RequestMgr   rMgr = new RequestMgr();
		ChatMgr      chat = new ChatMgr();

		for (String[] u : new String[][] { {CGV, "CAREGIVER", "박돌봄"}, {USER, "USER", "김보호"}, {OTH, "CAREGIVER", "이남남"} }) {
			MemberBean b = new MemberBean();
			b.setMemberId(u[0]); b.setPasswd("1234"); b.setMemberType(u[1]); b.setName(u[2]);
			b.setPhone("010-0000-0000"); b.setGu("해운대구");
			mMgr.insertMember(b);
		}

		/* ═══ 1. 돌보미 등록 · 재신청 (CGV-01) ═══ */
		System.out.println("\n[1] 돌보미 등록");
		CaregiverBean c = new CaregiverBean();
		c.setMemberId(CGV); c.setGender("F"); c.setAgeRange("40대"); c.setCareerYear(3);
		c.setCareerText("요양원 3년"); c.setIntro("어르신을 가족처럼 모시겠습니다");
		c.setDayBit("1010100"); c.setStartTime("09:00:00"); c.setEndTime("18:00:00"); c.setPay(15000); c.setPayNego("Y");
		Vector<CaregiverOptionBean> opts = new Vector<CaregiverOptionBean>();
		opts.add(opt(CGV, "TARGET", "SENIOR", null));
		opts.add(opt(CGV, "TASK", "식사 보조", null));
		opts.add(opt(CGV, "TASK", "기타", "말벗 서비스"));
		opts.add(opt(CGV, "REGION", "해운대구", null));
		Vector<UploadFileBean> files = new Vector<UploadFileBean>();
		UploadFileBean f = new UploadFileBean();
		f.setUseKind("CERT"); f.setOriginName("자격증.pdf"); f.setSavedName(CGV + "_cert_1_자격증.pdf"); f.setFileSize(100);
		files.add(f);
		cMgr.insertCaregiver(c, opts, files);
		CaregiverBean got = cMgr.getCaregiver(CGV);
		check("등록하면 승인 대기(PENDING)", got != null && "PENDING".equals(got.getApproveStatus()), got == null ? "행 없음" : got.getApproveStatus());
		check("소개 한글이 안 깨짐", got != null && "어르신을 가족처럼 모시겠습니다".equals(got.getIntro()), got == null ? "-" : got.getIntro());
		Vector<CaregiverOptionBean> tk = cMgr.listOption(CGV, "TASK");
		String etc = null;
		for (CaregiverOptionBean o : tk) if ("기타".equals(o.getCodeValue())) etc = o.getEtcText();
		check("기타 입력(etc_text) 한글이 안 깨짐", "말벗 서비스".equals(etc), "= " + etc);
		check("올린 자격증 파일을 찾음 (member_id 로)", cMgr.hasFile(CGV, "CERT") && !cMgr.hasFile(CGV, "PROFILE"), "");
		check("최근 파일명을 읽음", (CGV + "_cert_1_자격증.pdf").equals(cMgr.getSavedName(CGV, "CERT")), "");
		check("파일 주인이 member_id 에 적힘", CGV.equals(text(pool, "select member_id from upload_file where saved_name like '" + CGV + "\\_cert%' limit 1")), "");
		check("사진이 없으면 주소 null(이니셜)", cMgr.getPhotoSrc("/careshare", CGV) == null, "");
		exec(pool, "update member set profile_img='female_40s_01.jpg' where member_id='" + CGV + "'");
		check("member.profile_img 가 있으면 그 사진", "/careshare/img/profile/female_40s_01.jpg".equals(cMgr.getPhotoSrc("/careshare", CGV)), "");
		UploadFileBean pf = new UploadFileBean();
		pf.setUseKind("PROFILE"); pf.setOriginName("내사진.png"); pf.setSavedName(CGV + "_profile_2_내사진.png"); pf.setFileSize(10);
		Vector<UploadFileBean> pfs = new Vector<UploadFileBean>();
		pfs.add(pf);
		cMgr.insertUploadFiles(CGV, pfs);
		String psrc = cMgr.getPhotoSrc("/careshare", CGV);
		check("직접 올린 사진이 profile_img 보다 먼저", psrc != null && psrc.startsWith("/careshare/file?kind=PROFILE&name="), "");

		cMgr.reapplyCaregiver(c, opts, null);
		check("반려가 아니면 재신청이 아무것도 안 바꿈", "PENDING".equals(cMgr.getCaregiver(CGV).getApproveStatus())
		      && cMgr.listOption(CGV, "TASK").size() == 2, "");
		exec(pool, "update caregiver set approve_status='REJECTED', reject_reason='자격증 흐림' where member_id='" + CGV + "'");
		c.setPay(17000);
		cMgr.reapplyCaregiver(c, opts, null);
		got = cMgr.getCaregiver(CGV);
		check("반려 뒤 재신청 → 다시 PENDING, 반려 사유 지움", "PENDING".equals(got.getApproveStatus()) && got.getRejectReason() == null, got.getApproveStatus());
		check("재신청 내용이 반영됨", got.getPay() == 17000 && cMgr.listOption(CGV, "TASK").size() == 2, got.getPay() + "원");

		/* ═══ 2. 구직 공고 (CGV-06, 07) ═══ */
		System.out.println("\n[2] 구직 공고");
		JobPostBean p = new JobPostBean();
		p.setMemberId(CGV); p.setStartDate("2026-01-01"); p.setEndDate("2099-12-31"); p.setDayBit("1010100");
		p.setStartTime("09:00:00"); p.setEndTime("18:00:00"); p.setCareType("REGULAR"); p.setCareTypeEtc("");
		p.setPay(15000); p.setPayNego("Y"); p.setIntro("평일 주간 돌봄 구합니다");
		jMgr.insertPost(p);
		check("등록하면 모집 중 1건", jMgr.countOpen(CGV) == 1, jMgr.countOpen(CGV) + "건");
		Vector<JobPostBean> mine = jMgr.listByCaregiver(CGV);
		check("소개 한글이 안 깨짐", mine.size() == 1 && "평일 주간 돌봄 구합니다".equals(mine.get(0).getIntro()), "");
		int postNo = mine.get(0).getPostNo();

		JobPostBean edit = jMgr.getPost(postNo);
		edit.setMemberId(OTH); edit.setPay(99999);
		jMgr.updatePost(edit);                                   // 남의 아이디로 고치기
		check("남의 공고는 못 고침", jMgr.getPost(postNo).getPay() == 15000, jMgr.getPost(postNo).getPay() + "원");
		edit.setMemberId(CGV);
		jMgr.updatePost(edit);
		check("내 공고는 고쳐짐", jMgr.getPost(postNo).getPay() == 99999, "");
		jMgr.closePost(postNo, OTH);
		check("남이 마감시키지 못함", "OPEN".equals(jMgr.getPost(postNo).getStatus()), "");
		jMgr.closePost(postNo, CGV);
		check("내가 마감하면 CLOSED", "CLOSED".equals(jMgr.getPost(postNo).getStatus()) && jMgr.countOpen(CGV) == 0, "");

		p.setEndDate("2000-01-01");
		jMgr.insertPost(p);
		int oldNo = jMgr.listByCaregiver(CGV).get(0).getPostNo();
		check("기간이 지난 공고는 목록을 읽을 때 EXPIRED", "EXPIRED".equals(jMgr.getPost(oldNo).getStatus()), jMgr.getPost(oldNo).getStatus());

		/* ═══ 3. 돌보미 검색 (SCH-05) — 승인 후 ═══ */
		System.out.println("\n[3] 돌보미 검색");
		exec(pool, "update caregiver set approve_status='APPROVED' where member_id='" + CGV + "'");
		int n1 = cMgr.countList("해운대구", new String[] { "SENIOR" }, new String[] { "식사 보조" }, new String[] { "0" });
		Vector<CaregiverBean> l1 = cMgr.listSearch("해운대구", new String[] { "SENIOR" }, new String[] { "식사 보조" }, new String[] { "0" }, "rating", 0, 1000);
		check("조건에 맞는 돌보미가 나옴", contains(l1, CGV) && n1 == l1.size(), n1 + "명");
		check("다른 지역이면 안 나옴", !contains(cMgr.listSearch("기장군", null, null, null, "rating", 0, 1000), CGV), "");
		check("안 맞는 요일(화)이면 안 나옴", !contains(cMgr.listSearch(null, null, null, new String[] { "1" }, "rating", 0, 1000), CGV), "");
		exec(pool, "update caregiver set active_yn='N' where member_id='" + CGV + "'");
		check("쉬는 중이면 안 나옴", !contains(cMgr.listSearch(null, null, null, null, "pay", 0, 100000), CGV), "");
		exec(pool, "update caregiver set active_yn='Y' where member_id='" + CGV + "'");

		/* ═══ 4. 열린 요청서 · 문의 (CGV-08, MAT-06) ═══ */
		System.out.println("\n[4] 열린 요청서와 문의");
		CareRequestBean r = new CareRequestBean();
		r.setMemberId(USER); r.setTargetType("SENIOR"); r.setGu("해운대구"); r.setCareType("REGULAR");
		r.setStartDate("2099-01-01"); r.setDayBit("1010100"); r.setStartTime("09:00:00"); r.setEndTime("14:00:00");
		r.setPay(15000); r.setPayNego("Y"); r.setSituation("치매 초기 어머니"); r.setOfferYn("Y"); r.setStatus("RECRUIT");
		rMgr.insertRequest(r);
		int reqNo = r.getRequestNo();
		Vector<CareRequestBean> ol = rMgr.listOpenSearch("해운대구", "SENIOR", "REGULAR", null, null, null, "new", CGV, 0, 100000);
		boolean found = false;
		for (CareRequestBean x : ol) if (x.getRequestNo() == reqNo) found = true;
		check("열린 요청서 검색에 나옴", found && rMgr.countOpenSearch("해운대구", "SENIOR", "REGULAR", null, null, null, CGV) >= 1, ol.size() + "건");
		int fit = rMgr.countOpenSearch(null, null, null, null, CGV, "1010100", CGV);
		int fitOther = rMgr.countOpenSearch(null, null, null, null, OTH, "1010100", OTH);
		check("내 조건과 맞는 것만: 내 지역·대상이 있어야 나옴", fit >= 1 && fitOther == 0, "나 " + fit + " / 남 " + fitOther);

		CareRequestBean mine2 = new CareRequestBean();            // 돌보미가 쓴 자기 요청서
		mine2.setMemberId(CGV); mine2.setTargetType("SENIOR"); mine2.setGu("해운대구"); mine2.setCareType("REGULAR");
		mine2.setStartDate("2099-01-01"); mine2.setDayBit("1010100"); mine2.setStartTime("09:00:00"); mine2.setEndTime("14:00:00");
		mine2.setPay(15000); mine2.setPayNego("Y"); mine2.setSituation("내 가족 돌봄"); mine2.setOfferYn("Y"); mine2.setStatus("RECRUIT");
		rMgr.insertRequest(mine2);
		boolean seeOwn = false;
		for (CareRequestBean x : rMgr.listOpenSearch(null, null, null, null, null, null, "new", CGV, 0, 100000)) if (x.getRequestNo() == mine2.getRequestNo()) seeOwn = true;
		boolean seeByOther = false;
		for (CareRequestBean x : rMgr.listOpenSearch(null, null, null, null, null, null, "new", OTH, 0, 100000)) if (x.getRequestNo() == mine2.getRequestNo()) seeByOther = true;
		check("내가 쓴 요청서는 열린 요청서에서 빠짐(남에게는 보임)", !seeOwn && seeByOther, "내 목록 " + seeOwn + " / 남 목록 " + seeByOther);
		check("돌보미도 자기 요청서로 문의 가능(유형 무관)", chat.checkInquiry(mine2.getRequestNo(), CGV) == 0, "");

		check("모집 중 내 요청서는 문의 가능(0)", chat.checkInquiry(reqNo, USER) == 0, "");
		check("남의 요청서로는 문의 불가(1)", chat.checkInquiry(reqNo, OTH) == 1, "");
		check("연결이 아직 없음", chat.getLinkNo(reqNo, CGV) == 0, "");
		chat.insertLink(reqNo, CGV, "USER");
		int linkNo = chat.getLinkNo(reqNo, CGV);
		check("문의를 시작하면 연결이 생김", linkNo > 0, "link_no " + linkNo);
		chat.insertMessage(linkNo, USER, "안녕하세요 문의드립니다");
		Vector<CareLinkBean> wait = cMgr.listLink(CGV, "wait", 0, 10);
		check("돌보미 마이페이지 '문의·제안' 탭에 나옴", wait.size() == 1 && cMgr.countLink(CGV, "wait") == 1, wait.size() + "건");
		check("확정 전 보호자 이름은 성만 보임", wait.size() == 1 && "김○○".equals(wait.get(0).getCaregiverName()),
		      wait.size() == 1 ? wait.get(0).getCaregiverName() : "-");
		check("안 읽은 메시지 수", wait.size() == 1 && wait.get(0).getUnreadCount() == 1, "");
		for (int i = 0; i < 4; i++) {                             // 연결을 5개로 채운다
			String id = "tst_jbx" + i;
			MemberBean b = new MemberBean();
			b.setMemberId(id); b.setPasswd("1234"); b.setMemberType("CAREGIVER"); b.setName("가나다");
			b.setPhone("010"); b.setGu("남구");
			mMgr.insertMember(b);
			exec(pool, "insert into caregiver (member_id, approve_status) values ('" + id + "', 'APPROVED')");
			chat.insertLink(reqNo, id, "USER");
		}
		check("진행 중 연결이 5개면 더 못 만듦(2)", chat.checkInquiry(reqNo, USER) == 2, "");
		check("추천을 다시 계산할 요청서에 포함됨", cMgr.listRecalcRequestNo(CGV).contains(Integer.valueOf(reqNo)), "");

		/* ═══ 5. 커넥션이 새지 않는지 — 200번 ═══ */
		System.out.println("\n[5] 200번 불러도 멈추지 않는지");
		long st = System.currentTimeMillis();
		for (int i = 0; i < 200; i++) {
			cMgr.listSearch("해운대구", new String[] { "SENIOR" }, null, null, "rating", 0, 9);
			cMgr.countList(null, null, null, null);
			cMgr.listLink(CGV, "wait", 0, 8);
			cMgr.countLink(CGV, "link");
			cMgr.listRecalcRequestNo(CGV);
			cMgr.getSavedName(CGV, "PROFILE");
			jMgr.listByCaregiver(CGV);
			jMgr.countOpen(CGV);
			rMgr.listOpenSearch(null, null, null, null, null, null, "near", CGV, 0, 10);
			rMgr.countOpenSearch(null, null, null, null, CGV, "1010100", CGV);
			chat.checkInquiry(reqNo, USER);
			chat.getLinkNo(reqNo, CGV);
		}
		check("2,400번 호출 끝까지 돎", true, (System.currentTimeMillis() - st) + "ms");

		cleanup(pool);
		System.out.println("\n통과 " + ok + " / 실패 " + ng);
	}

	static CaregiverOptionBean opt(String id, String kind, String code, String etc) {
		CaregiverOptionBean o = new CaregiverOptionBean();
		o.setMemberId(id); o.setKind(kind); o.setCodeValue(code); o.setEtcText(etc);
		return o;
	}

	static boolean contains(Vector<CaregiverBean> v, String id) {
		for (CaregiverBean b : v) if (id.equals(b.getMemberId())) return true;
		return false;
	}

	static void cleanup(DBConnectionMgr pool) throws Exception {
		String in = "('" + CGV + "','" + USER + "','" + OTH + "','tst_jbx0','tst_jbx1','tst_jbx2','tst_jbx3')";
		exec(pool, "delete from chat_message where link_no in (select link_no from care_link where request_no in"
		         + " (select request_no from care_request where member_id in " + in + "))");
		exec(pool, "delete from care_link where request_no in (select request_no from care_request where member_id in " + in + ")");
		exec(pool, "delete from recommend where request_no in (select request_no from care_request where member_id in " + in + ")");
		exec(pool, "delete from request_option where request_no in (select request_no from care_request where member_id in " + in + ")");
		exec(pool, "delete from care_request where member_id in " + in);
		exec(pool, "delete from job_post where member_id in " + in);
		exec(pool, "delete from upload_file where member_id in " + in);
		exec(pool, "delete from caregiver_option where member_id in " + in);
		exec(pool, "delete from caregiver where member_id in " + in);
		exec(pool, "delete from member where member_id in " + in);
	}

	static String text(DBConnectionMgr pool, String sql) throws Exception {
		Connection con = pool.getConnection();
		Statement st = con.createStatement();
		ResultSet rs = st.executeQuery(sql);
		String v = rs.next() ? rs.getString(1) : null;
		pool.freeConnection(con, st, rs);
		return v;
	}

	static void exec(DBConnectionMgr pool, String sql) throws Exception {
		Connection con = pool.getConnection();
		Statement s = con.createStatement();
		s.executeUpdate(sql);
		pool.freeConnection(con, s);
	}
}
