package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Vector;

/**
 * 화면 안내 문구 — 케어 ① (팀장) 담당
 *
 * 기능 : 관리자가 화면에서 문구를 고친다 (강사님 지시 — 하드코딩 제거)
 * 테이블 : site_text
 *
 * 작성 규칙은 MemberMgr 와 같다.
 * 화면은 PageText 를 거쳐 getPage 로 한 번에 읽고, 고치는 일은 admin/siteTextProc.jsp 가 한다.
 */
public class SiteTextMgr {

	private DBConnectionMgr pool;

	public SiteTextMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/** site_text에 등록된 화면 이름을 중복 없이 읽는다. */
	public Vector<String> listPageKeys() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> vlist = new Vector<String>();

		try {
			con = pool.getConnection();
			sql = "select distinct page_key from site_text order by 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.add(rs.getString("page_key"));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 화면 하나의 문구를 관리 목록 순서로 읽는다. */
	public Vector<SiteTextBean> listPageTexts(String pageKey) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<SiteTextBean> vlist = new Vector<SiteTextBean>();

		try {
			con = pool.getConnection();
			sql = "select text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date"
				+ "  from site_text where page_key = ? order by 6, 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, pageKey);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.add(bind(rs));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 화면 하나의 문구를 한 번에 읽는다. 열쇠는 text_key.
	 * 문구마다 따로 읽으면 화면 하나에 쿼리가 스무 번 넘게 돈다.
	 * 표가 아직 없거나 DB 가 안 되면 빈 묶음을 돌려준다 (화면은 그 자리를 비운다).
	 */
	public HashMap<String, SiteTextBean> getPage(String pageKey) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		HashMap<String, SiteTextBean> map = new HashMap<String, SiteTextBean>();

		try {
			con = pool.getConnection();
			sql = "select text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date"
			    + "  from site_text where page_key = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, pageKey);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				SiteTextBean bean = bind(rs);
				map.put(bean.getTextKey(), bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return map;
	}

	/** 문구 하나. 없으면 null */
	public SiteTextBean getText(String textKey) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		SiteTextBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date"
			    + "  from site_text where text_key = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, textKey);
			rs = pstmt.executeQuery();
			if (rs.next()) bean = bind(rs);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 문구를 고친다. 누가 언제 고쳤는지 같이 남긴다 */
	public void updateText(String textKey, String content, String updId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update site_text set content = ?, upd_id = ?, upd_date = now()"
			    + " where text_key = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, content);
			pstmt.setString(2, updId);
			pstmt.setString(3, textKey);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 표에 없는 문구를 새로 넣는다.
	 * 화면에는 문구 이름이 있는데 DB 에 줄이 없을 때, 관리자가 "(문구 없음)" 을 채우면 여기로 온다.
	 */
	public void insertText(SiteTextBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into site_text (text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date)"
			    + " values (?, ?, ?, ?, ?, 99, ?, now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getTextKey());
			pstmt.setString(2, bean.getPageKey());
			pstmt.setString(3, bean.getLabel());
			pstmt.setString(4, bean.getContent());
			pstmt.setString(5, bean.getMultiYn());
			pstmt.setString(6, bean.getUpdId());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/* ── 관리자 "문구 수정" 탭에서 쓰는 화면 정보 (10월 7일 추가) ─────────────────
	   { 화면 이름(page_key), 묶음, 관리자에게 보일 이름, 화면 주소, 누구 화면으로 띄우나 }
	   주소의 {...} 는 previewPath 가 시연 자료의 번호로 채운다.
	   다섯째 칸이 비어 있으면 관리자 그대로 띄운다. CAREGIVER · USER · AGENCY 면 관리자가 들어갈 수 없는
	   화면이라, 시연 자료에서 그 회원을 하나 골라 그 회원 화면으로 띄운다 (SiteTextPreviewFilter).
	   AGENCYNEW 는 아직 기관 가입 신청을 하지 않은(또는 반려된) 기관 회원이다. 그런 회원이 없으면 목록으로만 고친다.
	   여기 없는 화면은 "기타" 묶음에 page_key 그대로 보이고, 화면 없이 목록으로만 고친다.
	   메뉴 이름처럼 관리자 화면에서만 쓰는 이름이라 DB 로 빼지 않는다. */
	private static final String[][] PAGES = {
		{"index",                 "공통",     "메인",               "/index.jsp",                                  ""},
		{"search",                "공통",     "통합 검색",          "/totalSearch.jsp",                            ""},
		{"alarm/list",            "공통",     "알림 목록",          "/alarm/list.jsp",                             ""},
		{"member/login",          "회원",     "로그인",             "/member/login.jsp",                           ""},
		{"member/join",           "회원",     "회원가입",           "/member/join.jsp",                            ""},
		{"member/zipcode",        "회원",     "주소 찾기 (작은 창)", "/member/zipcode.jsp",                         ""},
		{"mypage",                "회원",     "마이페이지",         "/mypage/index.jsp",                           ""},
		{"member/caregiverjoin",  "회원",     "돌보미 등록",        "/member/caregiverJoin.jsp?mode=edit",         "CAREGIVER"},
		{"share/agencyjoin",      "회원",     "기관 가입 신청",     "/share/agencyJoin",                           "AGENCYNEW"},
		{"care/home",             "케어",     "돌봄 찾기 홈",       "/care/home.jsp",                              ""},
		{"care/requestform",      "케어",     "요청서 작성",        "/care/requestForm.jsp",                       ""},
		{"care/recommend",        "케어",     "추천 돌보미",        "/care/recommend.jsp?request_no={myreq}",      "USER"},
		{"care/caregiverlist",    "케어",     "돌보미 찾기",        "/care/caregiverList.jsp",                     ""},
		{"care/caregiverprofile", "케어",     "돌보미 프로필",      "/care/caregiverProfile.jsp?id={cgv}",         ""},
		{"care/requestlist",      "케어",     "열린 요청서",        "/care/requestList.jsp",                       ""},
		{"care/offer",            "케어",     "제안 보내기",        "/care/offer.jsp?request_no={openreq}",        "CAREGIVER"},
		{"care/requestsend",      "케어",     "돌봄 요청 보내기",   "/care/requestSend.jsp?id={cgv}",              ""},
		{"care/jobpost",          "케어",     "구직 공고 작성",     "/care/jobPost.jsp",                           "CAREGIVER"},
		{"care/caregivermypage",  "케어",     "돌보미 마이페이지",  "/care/caregiverMypage.jsp",                   "CAREGIVER"},
		{"care/chatlist",         "케어",     "대화 목록",          "/care/chatList.jsp",                          "CAREGIVER"},
		{"care/chat",             "케어",     "대화방",             "/care/chat.jsp?link_no={chatlink}",           "CAREGIVER"},
		{"care/matchdetail",      "케어",     "매칭 상세",          "/care/matchDetail.jsp?link_no={matchlink}",   "CAREGIVER"},
		{"share/search",          "쉐어",     "물품 검색 결과",     "/share/search.jsp",                           ""},
		{"share/agencydetail",    "쉐어",     "기관 상세",          "/share/agencyDetail.jsp?agency_no={agency}",  ""},
		{"share/rentalform",      "쉐어",     "대여 신청",          "/share/rentalForm.jsp?product_no={product}",  ""},
		{"share/dashboard",       "쉐어",     "기관 대시보드",      "/share/dashboard.jsp",                        "AGENCY"},
		{"share/itemlist",        "쉐어",     "기관 물품 관리",     "/share/itemList.jsp",                         "AGENCY"},
		{"share/rentalmanage",    "쉐어",     "기관 신청 관리",     "/share/rentalManage.jsp",                     "AGENCY"},
		{"share/qnamanage",       "쉐어",     "기관 후기·질문 관리", "/share/qnaManage.jsp",                        "AGENCY"},
		{"community/home",        "커뮤니티", "커뮤니티 홈",        "/community/home.jsp",                         ""},
		{"community/list",        "커뮤니티", "게시글 목록",        "/community/list.jsp",                         ""},
		{"community/read",        "커뮤니티", "게시글 보기",        "/community/read.jsp?board_no={board}&stxView=1", ""},
		{"community/write",       "커뮤니티", "글쓰기",             "/community/write.jsp",                        ""}
	};
	/** 화면 묶음 순서. 맨 끝은 PAGES 에 없는 화면 */
	public static final String[] GROUPS = {"공통", "회원", "케어", "쉐어", "커뮤니티", "기타"};

	private static String[] pageInfo(String pageKey) {
		for (int i = 0; i < PAGES.length; i++) if (PAGES[i][0].equals(pageKey)) return PAGES[i];
		return null;
	}
	/** 관리자에게 보일 화면 이름. 모르는 화면이면 page_key 그대로 */
	public static String pageName(String pageKey) {
		String[] p = pageInfo(pageKey);
		return p == null ? pageKey : p[2];
	}
	/** 화면 묶음 (공통 · 회원 · 케어 · 쉐어 · 커뮤니티 · 기타) */
	public static String pageGroup(String pageKey) {
		String[] p = pageInfo(pageKey);
		return p == null ? "기타" : p[1];
	}
	/** 화면 목록 순서 (PAGES 의 순서, 모르는 화면은 맨 뒤) */
	public static int pageOrder(String pageKey) {
		for (int i = 0; i < PAGES.length; i++) if (PAGES[i][0].equals(pageKey)) return i;
		return 999;
	}

	/** 관리자 대신 누구 화면으로 띄우는지 (돌보미 · 보호자 · 기관). 관리자 그대로면 null */
	public static String previewRole(String pageKey) {
		String[] p = pageInfo(pageKey);
		if (p == null) return null;
		if ("CAREGIVER".equals(p[4])) return "돌보미";
		if ("USER".equals(p[4])) return "보호자";
		if ("AGENCY".equals(p[4])) return "기관";
		if ("AGENCYNEW".equals(p[4])) return "가입 신청 전 기관";
		return null;
	}

	/**
	 * 문구가 있는 화면과 화면마다 문구 수. 열쇠는 page_key, 순서는 PAGES 순서.
	 */
	public LinkedHashMap<String, Integer> listPageCount() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> keys = new Vector<String>();
		HashMap<String, Integer> cnt = new HashMap<String, Integer>();
		LinkedHashMap<String, Integer> map = new LinkedHashMap<String, Integer>();

		try {
			con = pool.getConnection();
			sql = "select page_key, count(*) cnt from site_text group by page_key order by 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				keys.add(rs.getString("page_key"));
				cnt.put(rs.getString("page_key"), Integer.valueOf(rs.getInt("cnt")));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		Collections.sort(keys, new Comparator<String>() {
			public int compare(String a, String b) {
				int d = pageOrder(a) - pageOrder(b);
				return d != 0 ? d : a.compareTo(b);
			}
		});
		for (int i = 0; i < keys.size(); i++) map.put(keys.get(i), cnt.get(keys.get(i)));
		return map;
	}

	/**
	 * 관리자 문구 수정 탭에서 띄울 화면 주소 (앞에 contextPath 는 붙이지 않는다).
	 * 번호가 있어야 열리는 화면은 시연 자료에서 하나 골라 채운다.
	 * 관리자가 들어갈 수 없는 화면은 시연 자료의 회원을 하나 골라 주소 끝에 stxAs=회원아이디 를 붙인다.
	 * 그러면 SiteTextPreviewFilter 가 그 요청 하나만 그 회원 화면으로 보여 준다.
	 * 고를 자료가 없거나 모르는 화면이면 null.
	 */
	public String previewPath(String pageKey) {
		String[] p = pageInfo(pageKey);
		if (p == null) return null;
		String path = p[3];

		/* 누구 화면으로 띄우나 — 자료가 가장 많은 회원을 고른다 */
		String asId = null;
		if ("CAREGIVER".equals(p[4])) {
			asId = firstValue("select c.member_id from caregiver c join member m on m.member_id = c.member_id"
			                + " where c.approve_status = 'APPROVED' and c.active_yn = 'Y' and m.status = 'ACTIVE'"
			                + " order by (select count(*) from care_link l where l.caregiver_id = c.member_id) desc, c.member_id limit 1");
		} else if ("USER".equals(p[4])) {
			asId = firstValue("select r.member_id from care_request r join member m on m.member_id = r.member_id"
			                + " where r.status = 'RECRUIT' and m.status = 'ACTIVE' and m.member_type = 'USER'"
			                + " order by (select count(*) from recommend x where x.request_no = r.request_no) desc, r.request_no desc limit 1");
		} else if ("AGENCY".equals(p[4])) {
			/* 기관 신청 관리 화면은 열릴 때 연체 처리(상태 변경 · 알림 · 대여 등급 재산정)를 한다.
			   미리 보기 때문에 그 일이 생기지 않게, 연체 건과 내일 반납할 건이 없는 기관만 고른다 */
			asId = firstValue("select a.member_id from agency a join member m on m.member_id = a.member_id"
			                + " where a.approve_status = 'APPROVED' and m.status = 'ACTIVE'"
			                + " and not exists (select 1 from rental r join product d on d.product_no = r.product_no"
			                + "                 where d.agency_no = a.agency_no and (r.status = 'OVERDUE'"
			                + "                   or (r.status = 'RENTED' and r.due_date <= date_add(curdate(), interval 1 day))))"
			                + " order by (select count(*) from rental r join product d on d.product_no = r.product_no"
			                + "           where d.agency_no = a.agency_no) desc, a.agency_no limit 1");
		} else if ("AGENCYNEW".equals(p[4])) {
			/* 기관 가입 신청 화면은 아직 신청하지 않았거나 반려된 기관 회원만 열린다 (AgencyJoinServlet).
			   그런 회원이 없으면 null 이 되어 목록으로만 고친다 (10월 8일 추가) */
			asId = firstValue("select m.member_id from member m left join agency a on a.member_id = m.member_id"
			                + " where m.member_type = 'AGENCY' and m.status = 'ACTIVE'"
			                + " and (a.agency_no is null or a.approve_status = 'REJECTED')"
			                + " order by m.member_id limit 1");
		}
		if (p[4].length() > 0 && asId == null) return null;

		if (path.indexOf("{cgv}") >= 0) {
			String v = firstValue("select member_id from caregiver where approve_status = 'APPROVED' and active_yn = 'Y'"
			                    + " order by review_count desc, member_id limit 1");
			if (v == null) return null;
			path = path.replace("{cgv}", v);
		}
		if (path.indexOf("{agency}") >= 0) {
			String v = firstValue("select agency_no from agency where approve_status = 'APPROVED' order by 1 limit 1");
			if (v == null) return null;
			path = path.replace("{agency}", v);
		}
		if (path.indexOf("{product}") >= 0) {
			/* 승인된 기관의 제품만 고른다. 승인 전 기관 제품은 대여 신청 화면이 열리지 않는다 (10월 8일 수정) */
			String v = firstValue("select p.product_no from product p join agency a on a.agency_no = p.agency_no"
			                    + " where a.approve_status = 'APPROVED'"
			                    + " order by p.rental_count desc, p.product_no limit 1");
			if (v == null) return null;
			path = path.replace("{product}", v);
		}
		/* 숨김 · 삭제가 아닌 질문 글 중 답변과 댓글이 가장 많은 글 (게시글 보기) — 답변 · 댓글 칸 문구가 다 보이게 (10월 8일 추가) */
		if (path.indexOf("{board}") >= 0) {
			String v = firstValue("select b.board_no from board b where b.category = 'QNA' and b.status not in ('HIDDEN', 'DELETED')"
			                    + " order by (select count(*) from answer a where a.board_no = b.board_no)"
			                    + "        + (select count(*) from comment c where c.target_kind = 'BOARD' and c.target_no = b.board_no) desc,"
			                    + " b.board_no desc limit 1");
			if (v == null) return null;
			path = path.replace("{board}", v);
		}
		/* 보호자 본인의 모집 중 요청서 (추천 돌보미) */
		if (path.indexOf("{myreq}") >= 0) {
			String v = firstValue("select r.request_no from care_request r where r.member_id = ? and r.status = 'RECRUIT'"
			                    + " order by (select count(*) from recommend x where x.request_no = r.request_no) desc, r.request_no desc limit 1", asId);
			if (v == null) return null;
			path = path.replace("{myreq}", v);
		}
		/* 돌보미가 아직 제안하지 않은 모집 중 요청서 (제안 보내기) */
		if (path.indexOf("{openreq}") >= 0) {
			String v = firstValue("select r.request_no from care_request r where r.status = 'RECRUIT' and r.offer_yn = 'Y'"
			                    + " and not exists (select 1 from care_link l where l.request_no = r.request_no and l.caregiver_id = ?)"
			                    + " order by r.request_no desc limit 1", asId);
			if (v == null) return null;
			path = path.replace("{openreq}", v);
		}
		/* 돌보미의 대화방. 대화방을 열면 상대 메시지가 읽음으로 바뀌므로 안 읽은 메시지가 없는 방만 고른다 */
		if (path.indexOf("{chatlink}") >= 0) {
			String v = firstValue("select l.link_no from care_link l where l.caregiver_id = ?"
			                    + " and not exists (select 1 from chat_message m where m.link_no = l.link_no"
			                    + "                 and m.sender_id != l.caregiver_id and m.read_yn = 'N')"
			                    + " order by (select count(*) from chat_message m where m.link_no = l.link_no) desc, l.link_no desc limit 1", asId);
			if (v == null) return null;
			path = path.replace("{chatlink}", v);
		}
		/* 돌보미의 확정된 매칭 (진행 중 → 완료 → 취소 순) */
		if (path.indexOf("{matchlink}") >= 0) {
			String v = firstValue("select l.link_no from care_link l join care_request r on r.request_no = l.request_no"
			                    + " where l.caregiver_id = ? and l.status = 'ACCEPTED'"
			                    + " order by field(r.status, 'MATCHED', 'DONE', 'CANCELED'), l.link_no desc limit 1", asId);
			if (v == null) return null;
			path = path.replace("{matchlink}", v);
		}

		if (asId != null) {
			try {
				path += (path.indexOf("?") >= 0 ? "&" : "?") + "stxAs=" + java.net.URLEncoder.encode(asId, "UTF-8");
			} catch (Exception e2) {
				return null;
			}
		}
		return path;
	}

	/**
	 * 사람 이름 목록 — 회원(보호자 · 돌보미) 이름과 대여 신청서의 받는 분 · 실제 사용자 이름.
	 * 관리자 문구 수정 탭이 그 회원 화면으로 띄울 때 화면에 나오는 이름을 가리는 데 쓴다 (10월 7일 추가).
	 * 기관 이름은 상호라서 넣지 않는다.
	 */
	public Vector<String> listPersonNames() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> list = new Vector<String>();

		try {
			con = pool.getConnection();
			sql = "select name from member where member_type in ('USER', 'CAREGIVER')"
			    + " union select recv_name from rental"
			    + " union select user_name from rental";
			sql = "select name from (" + sql + ") t where char_length(name) >= 2"
			    + " order by char_length(name) desc, name";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) list.add(rs.getString("name"));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return list;
	}

	/* 쿼리 결과 첫 줄 첫 칸. ? 자리는 차례대로 values 로 채운다. 없으면 null */
	private String firstValue(String sql, String... values) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String value = null;

		try {
			con = pool.getConnection();
			pstmt = con.prepareStatement(sql);
			for (int i = 0; i < values.length; i++) pstmt.setString(i + 1, values[i]);
			rs = pstmt.executeQuery();
			if (rs.next()) value = rs.getString(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return value;
	}

	/* ResultSet 한 줄을 Bean 으로 옮긴다 */
	private SiteTextBean bind(ResultSet rs) throws Exception {
		SiteTextBean bean = new SiteTextBean();
		bean.setTextKey(rs.getString("text_key"));
		bean.setPageKey(rs.getString("page_key"));
		bean.setLabel(rs.getString("label"));
		bean.setContent(rs.getString("content"));
		bean.setMultiYn(rs.getString("multi_yn"));
		bean.setSortNo(rs.getInt("sort_no"));
		bean.setUpdId(rs.getString("upd_id"));
		bean.setUpdDate(rs.getString("upd_date"));
		return bean;
	}
}
