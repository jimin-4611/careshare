package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.HashMap;
import java.util.Map;
import java.util.Vector;

import careshare.care.CaregiverBean;
import careshare.care.JobMgr;
import careshare.care.RecommendMgr;
import careshare.community.BoardBean;
import careshare.community.ReportBean;
import careshare.share.AgencyBean;
import careshare.share.ProductMgr;
import careshare.share.RentalMgr;

/**
 * 관리자 기능 — 쉐어 ① 담당
 *
 * 화면 24 관리자
 * 기능 : ADM-01 ~ ADM-08
 *
 * 관리자 화면의 단계별 기능을 구현한다.
 */
public class AdminMgr {

	private DBConnectionMgr pool;
	private static final String SUSPEND_ALARM_PREFIX = "이용이 정지되었습니다. 사유: ";
	private static final int MAX_SUSPEND_REASON_LENGTH = 200 - SUSPEND_ALARM_PREFIX.length();

	public AdminMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 승인 상태별 기관 목록 조회 (ADM-01)
	 *
	 * status :
	 *   PENDING  = 승인 대기
	 *   APPROVED = 승인
	 *   REJECTED = 반려
	 */
	public Vector<AgencyBean> listAgency(String status) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AgencyBean> vlist = new Vector<AgencyBean>();

		try {
			con = pool.getConnection();

			sql = "select * from agency"
				+ " where approve_status = ?"
				+ " and member_id is not null"
				+ " order by 16 desc";

			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);

			rs = pstmt.executeQuery();

			while (rs.next()) {
				AgencyBean bean = new AgencyBean();

				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));

				vlist.addElement(bean);
			}

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return vlist;
	}

	/** 승인 상태별 기관 수 조회 (ADM-01 페이징). */
	public int countAgency(String status) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from agency"
				+ " where approve_status = ?"
				+ " and member_id is not null";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return count;
	}

	/** 승인 상태별 기관 목록을 페이지 범위로 조회한다 (ADM-01 페이징). */
	public Vector<AgencyBean> listAgency(String status, int start, int count) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AgencyBean> vlist = new Vector<AgencyBean>();

		try {
			con = pool.getConnection();
			sql = "select * from agency"
				+ " where approve_status = ?"
				+ " and member_id is not null"
				+ " order by 16 desc"
				+ " limit ?, ?";

			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);
			pstmt.setInt(2, start);
			pstmt.setInt(3, count);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				AgencyBean bean = new AgencyBean();

				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAgencyName(rs.getString("agency_name"));
				bean.setAgencyType(rs.getString("agency_type"));
				bean.setAgencyCode(rs.getString("agency_code"));
				bean.setBizNo(rs.getString("biz_no"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setPhone(rs.getString("phone"));
				bean.setOpenTime(rs.getString("open_time"));
				bean.setIntro(rs.getString("intro"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setRegDate(rs.getString("reg_date"));

				vlist.addElement(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return vlist;
	}

	/**
	 * 승인 대기 기관을 승인 또는 반려한다 (ADM-01).
	 * 이미 처리된 기관은 다시 바꾸지 않는다.
	 */
	public void updateAgencyApprove(int agencyNo, String approveStatus, String rejectReason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		if (!"APPROVED".equals(approveStatus) && !"REJECTED".equals(approveStatus)) {
			return;
		}

		try {
			con = pool.getConnection();
			sql = "update agency"
				+ " set approve_status = ?, reject_reason = ?"
				+ " where agency_no = ?"
				+ " and approve_status = 'PENDING'"
				+ " and member_id is not null";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, approveStatus);
			pstmt.setString(2, rejectReason);
			pstmt.setInt(3, agencyNo);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 승인 상태별 돌보미 목록 조회 (ADM-02) */
	public Vector<CaregiverBean> listCaregiver(String status) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CaregiverBean> vlist = new Vector<CaregiverBean>();

		try {
			con = pool.getConnection();
			sql = "select member_id, gender, age_range, career_year, career_text, intro,"
				+ " day_bit, start_time, end_time, pay, pay_nego, approve_status,"
				+ " reject_reason, active_yn, avg_rating, review_count, match_done_count,"
				+ " response_rate, answer_pick_count, reg_date"
				+ " from caregiver where approve_status = ? order by 20 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CaregiverBean bean = new CaregiverBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setGender(rs.getString("gender"));
				bean.setAgeRange(rs.getString("age_range"));
				bean.setCareerYear(rs.getInt("career_year"));
				bean.setCareerText(rs.getString("career_text"));
				bean.setIntro(rs.getString("intro"));
				bean.setDayBit(rs.getString("day_bit"));
				bean.setStartTime(rs.getString("start_time"));
				bean.setEndTime(rs.getString("end_time"));
				bean.setPay(rs.getInt("pay"));
				bean.setPayNego(rs.getString("pay_nego"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setActiveYn(rs.getString("active_yn"));
				bean.setAvgRating(rs.getDouble("avg_rating"));
				bean.setReviewCount(rs.getInt("review_count"));
				bean.setMatchDoneCount(rs.getInt("match_done_count"));
				bean.setResponseRate(rs.getInt("response_rate"));
				bean.setAnswerPickCount(rs.getInt("answer_pick_count"));
				bean.setRegDate(rs.getString("reg_date"));
				vlist.addElement(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 승인 상태별 돌보미 수 조회 (ADM-02 페이징). */
	public int countCaregiver(String status) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from caregiver where approve_status = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return count;
	}

	/** 승인 상태별 돌보미 목록을 페이지 범위로 조회한다 (ADM-02 페이징). */
	public Vector<CaregiverBean> listCaregiver(String status, int start, int count) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CaregiverBean> vlist = new Vector<CaregiverBean>();

		try {
			con = pool.getConnection();
			sql = "select member_id, gender, age_range, career_year, career_text, intro,"
				+ " day_bit, start_time, end_time, pay, pay_nego, approve_status,"
				+ " reject_reason, active_yn, avg_rating, review_count, match_done_count,"
				+ " response_rate, answer_pick_count, reg_date"
				+ " from caregiver where approve_status = ? order by 20 desc limit ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, status);
			pstmt.setInt(2, start);
			pstmt.setInt(3, count);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CaregiverBean bean = new CaregiverBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setGender(rs.getString("gender"));
				bean.setAgeRange(rs.getString("age_range"));
				bean.setCareerYear(rs.getInt("career_year"));
				bean.setCareerText(rs.getString("career_text"));
				bean.setIntro(rs.getString("intro"));
				bean.setDayBit(rs.getString("day_bit"));
				bean.setStartTime(rs.getString("start_time"));
				bean.setEndTime(rs.getString("end_time"));
				bean.setPay(rs.getInt("pay"));
				bean.setPayNego(rs.getString("pay_nego"));
				bean.setApproveStatus(rs.getString("approve_status"));
				bean.setRejectReason(rs.getString("reject_reason"));
				bean.setActiveYn(rs.getString("active_yn"));
				bean.setAvgRating(rs.getDouble("avg_rating"));
				bean.setReviewCount(rs.getInt("review_count"));
				bean.setMatchDoneCount(rs.getInt("match_done_count"));
				bean.setResponseRate(rs.getInt("response_rate"));
				bean.setAnswerPickCount(rs.getInt("answer_pick_count"));
				bean.setRegDate(rs.getString("reg_date"));
				vlist.addElement(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 승인 대기 돌보미를 승인 또는 반려한다 (ADM-02). */
	public void updateCaregiverApprove(String memberId, String approveStatus, String rejectReason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		if (!"APPROVED".equals(approveStatus) && !"REJECTED".equals(approveStatus)) {
			return;
		}

		try {
			con = pool.getConnection();
			sql = "update caregiver"
				+ " set approve_status = ?, reject_reason = ?"
				+ " where member_id = ? and approve_status = 'PENDING'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, approveStatus);
			pstmt.setString(2, rejectReason);
			pstmt.setString(3, memberId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 관리자용 전체 회원 목록 조회 (ADM-04). 비밀번호는 읽지 않는다. */
	public Vector<MemberBean> listMember() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<MemberBean> vlist = new Vector<MemberBean>();

		try {
			con = pool.getConnection();
			sql = "select member_id, member_type, name, phone, email, zipcode, addr1, addr2, gu,"
				+ " care_grade_yn, rent_grade, match_grade, status, profile_img, reg_date"
				+ " from member order by 15 desc";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				MemberBean bean = new MemberBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setMemberType(rs.getString("member_type"));
				bean.setName(rs.getString("name"));
				bean.setPhone(rs.getString("phone"));
				bean.setEmail(rs.getString("email"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setCareGradeYn(rs.getString("care_grade_yn"));
				bean.setRentGrade(rs.getString("rent_grade"));
				bean.setMatchGrade(rs.getString("match_grade"));
				bean.setStatus(rs.getString("status"));
				bean.setProfileImg(rs.getString("profile_img"));
				bean.setRegDate(rs.getString("reg_date"));
				vlist.addElement(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 관리자용 전체 회원 수 조회 (ADM-04 페이징). */
	public int countMember() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from member";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 관리자용 회원 목록을 페이지 범위로 조회한다 (ADM-04 페이징). */
	public Vector<MemberBean> listMember(int start, int count) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<MemberBean> vlist = new Vector<MemberBean>();

		try {
			con = pool.getConnection();
			sql = "select member_id, member_type, name, phone, email, zipcode, addr1, addr2, gu,"
				+ " care_grade_yn, rent_grade, match_grade, status, profile_img, reg_date"
				+ " from member order by 15 desc limit ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, start);
			pstmt.setInt(2, count);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				MemberBean bean = new MemberBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setMemberType(rs.getString("member_type"));
				bean.setName(rs.getString("name"));
				bean.setPhone(rs.getString("phone"));
				bean.setEmail(rs.getString("email"));
				bean.setZipcode(rs.getString("zipcode"));
				bean.setAddr1(rs.getString("addr1"));
				bean.setAddr2(rs.getString("addr2"));
				bean.setGu(rs.getString("gu"));
				bean.setCareGradeYn(rs.getString("care_grade_yn"));
				bean.setRentGrade(rs.getString("rent_grade"));
				bean.setMatchGrade(rs.getString("match_grade"));
				bean.setStatus(rs.getString("status"));
				bean.setProfileImg(rs.getString("profile_img"));
				bean.setRegDate(rs.getString("reg_date"));
				vlist.addElement(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 관리자 회원 목록에 표시할 회원별 경고 횟수 (ADM-04). 같은 신고 대상은 한 번만 센다. */
	public Map<String, Integer> listMemberWarnCount() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Map<String, Integer> warnCount = new HashMap<String, Integer>();

		try {
			con = pool.getConnection();
			sql = "select w.member_id, count(*) as warn_count"
				+ " from ("
				+ " select distinct r.target_kind, r.target_no,"
				+ "        coalesce(b.member_id, a.member_id, l.caregiver_id) as member_id"
				+ " from report r"
				+ " left join board b on r.target_kind = 'BOARD' and r.target_no = b.board_no"
				+ " left join agency a on r.target_kind = 'AGENCY' and r.target_no = a.agency_no"
				+ " left join care_link l on r.target_kind = 'LINK' and r.target_no = l.link_no"
				+ " where r.process_result = 'WARN'"
				+ " ) w"
				+ " where w.member_id is not null"
				+ " group by w.member_id";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				warnCount.put(rs.getString("member_id"), Integer.valueOf(rs.getInt("warn_count")));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return warnCount;
	}

	/* ── 숨김 게시글 목록 (ADM-05 하위 탭) ─────────────────────── */

	/** 숨김 게시글 목록의 작성자 이름은 기존 게시글 목록과 같은 방식으로 표시한다. */
	private String maskName(String name) {
		if (name == null || name.length() == 0) return "";
		StringBuffer sb = new StringBuffer();
		sb.append(name.charAt(0));
		for (int i = 1; i < name.length(); i++) sb.append("○");
		return sb.toString();
	}

	private BoardBean bindHiddenBoard(ResultSet rs) throws Exception {
		BoardBean bean = new BoardBean();
		bean.setBoardNo(rs.getInt("board_no"));
		bean.setMemberId(rs.getString("member_id"));
		bean.setTitle(rs.getString("title"));
		bean.setGu(rs.getString("gu"));
		bean.setStatus(rs.getString("status"));
		bean.setRegDate(rs.getString("reg_date"));
		bean.setWriterName("WITHDRAWN".equals(rs.getString("member_status"))
				? "탈퇴한 회원" : maskName(rs.getString("name")));
		return bean;
	}

	/** 숨김 게시글 수를 조회한다. 신고 이력 유무와 관계없이 board.status만 본다. */
	public int countHiddenBoard() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from board where status = 'HIDDEN'";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 숨김 게시글을 중복 없이 페이지 단위로 조회한다. */
	public Vector<BoardBean> listHiddenBoard(int start, int count) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			sql = "select b.board_no, b.member_id, b.title, b.gu, b.status, b.reg_date, "
				+ "m.name, m.status as member_status "
				+ "from board b join member m on b.member_id = m.member_id "
				+ "where b.status = 'HIDDEN' "
				+ "order by b.reg_date desc, b.board_no desc limit ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, start);
			pstmt.setInt(2, count);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement(bindHiddenBoard(rs));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 화면 24 KPI용 진행 중 매칭 수. 확정되고 아직 완료되지 않은 연결만 센다. */
	public int countActiveMatch() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from care_link l join care_request r on r.request_no = l.request_no"
				+ " where l.status = 'ACCEPTED' and r.status = 'MATCHED'";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 화면 24 KPI용 대여 중 물품 수. 연체 건도 아직 반납 전이므로 함께 센다. */
	public int countActiveRental() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from rental where status in ('RENTED', 'OVERDUE')";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 회원 이용 상태를 정지 또는 해제로 바꾸고 대상 회원에게 알림을 남긴다 (ADM-04). */
	public void updateMemberStatus(String memberId, String status, String reason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		boolean oldAutoCommit = true;
		int changed = 0;
		String trimmedReason = reason == null ? null : reason.trim();

		if (!"ACTIVE".equals(status) && !"SUSPENDED".equals(status)) {
			return;
		}
		if ("SUSPENDED".equals(status)
			&& (trimmedReason == null || "".equals(trimmedReason)
				|| trimmedReason.length() > MAX_SUSPEND_REASON_LENGTH)) {
			return;
		}

		try {
			con = pool.getConnection();
			oldAutoCommit = con.getAutoCommit();
			con.setAutoCommit(false);
			if ("SUSPENDED".equals(status)) {
				sql = "update member set status = 'SUSPENDED'"
					+ " where member_id = ? and status = 'ACTIVE' and member_type != 'ADMIN'";
			} else {
				sql = "update member set status = 'ACTIVE'"
					+ " where member_id = ? and status = 'SUSPENDED' and member_type != 'ADMIN'";
			}
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			changed = pstmt.executeUpdate();
			pstmt.close();
			pstmt = null;

			if (changed == 1) {
				sql = "insert into alarm (member_id, alarm_kind, content, link_url)"
					+ " values (?, 'ADMIN', ?, ?)";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, memberId);
				pstmt.setString(2, "SUSPENDED".equals(status)
					? SUSPEND_ALARM_PREFIX + trimmedReason
					: "이용 정지가 해제되었습니다.");
				pstmt.setString(3, null);
				pstmt.executeUpdate();
			}
			con.commit();
		} catch (Exception e) {
			try { if (con != null) con.rollback(); } catch (Exception e2) {}
			e.printStackTrace();
		} finally {
			try { if (con != null) con.setAutoCommit(oldAutoCommit); } catch (Exception e2) {}
			pool.freeConnection(con, pstmt);
		}
	}

	/* ── 신고 (ADM-05) ────────────────────────────────────────────
	   신고 대상은 게시글 · 기관 · 매칭 상대 세 가지다 (target_kind + target_no).
	   대상이 세 표로 갈려서 외래키를 걸 수 없으므로 목록을 읽을 때
	   case 로 대상 이름을 같이 가져온다. 화면에서 한 줄마다 또 읽지 않게 하려는 것이다.
	   ────────────────────────────────────────────────────────── */

	/** 신고 목록에서 대상 이름까지 같이 읽는 select 문. listReport · getReport 가 같이 쓴다. */
	private static final String REPORT_SQL =
		  "select r.report_no, r.target_kind, r.target_no, r.member_id, r.reason, "
		+ "       r.process_result, r.process_date, r.reg_date, "
		+ "       case r.target_kind "
		+ "         when 'BOARD'  then (select b.title       from board  b where b.board_no  = r.target_no) "
		+ "         when 'AGENCY' then (select a.agency_name from agency a where a.agency_no = r.target_no) "
		+ "         when 'LINK'   then (select concat(m.name, ' 돌보미') "
		+ "                               from care_link l, member m "
		+ "                              where m.member_id = l.caregiver_id "
		+ "                                and l.link_no = r.target_no) "
		+ "       end as target_name "
		+ "  from report r ";

	/** 읽은 한 줄을 ReportBean 에 담는다. listReport · getReport 가 같이 쓴다. */
	private ReportBean bindReport(ResultSet rs) throws Exception {
		ReportBean bean = new ReportBean();
		bean.setReportNo(rs.getInt("report_no"));
		bean.setTargetKind(rs.getString("target_kind"));
		bean.setTargetNo(rs.getInt("target_no"));
		bean.setMemberId(rs.getString("member_id"));
		bean.setReason(rs.getString("reason"));
		bean.setProcessResult(rs.getString("process_result"));
		bean.setProcessDate(rs.getString("process_date"));
		bean.setRegDate(rs.getString("reg_date"));
		bean.setTargetName(rs.getString("target_name"));
		return bean;
	}

	/** 아직 처리하지 않은 신고 목록 조회 (ADM-05). 오래된 신고가 아래로 가게 최근 순으로 읽는다. */
	public Vector<ReportBean> listReport() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ReportBean> vlist = new Vector<ReportBean>();

		try {
			con = pool.getConnection();
			sql = REPORT_SQL + " where r.process_result = 'WAIT' order by 8 desc, 1 desc";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement(bindReport(rs));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 아직 처리하지 않은 신고 수를 조회한다 (ADM-05 대기 탭 페이징). */
	public int countWaitReport() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from report where process_result = 'WAIT'";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 아직 처리하지 않은 신고 목록을 페이지 단위로 조회한다. */
	public Vector<ReportBean> listReport(int start, int count) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ReportBean> vlist = new Vector<ReportBean>();

		try {
			con = pool.getConnection();
			sql = REPORT_SQL + " where r.process_result = 'WAIT' order by 8 desc, 1 desc limit ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, start);
			pstmt.setInt(2, count);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement(bindReport(rs));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 처리 완료 신고 목록 수를 조회한다 (ADM-05 처리 완료 하위 탭). */
	public int countProcessedReport() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from report where process_result != 'WAIT'";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 처리 완료 신고를 페이지 단위로 조회한다. */
	public Vector<ReportBean> listProcessedReport(int start, int count) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ReportBean> vlist = new Vector<ReportBean>();

		try {
			con = pool.getConnection();
			sql = REPORT_SQL + " where r.process_result != 'WAIT' order by 7 desc, 1 desc limit ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, start);
			pstmt.setInt(2, count);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement(bindReport(rs));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 신고 한 건 조회 (ADM-05). 처리 전후 상태를 확인할 때 쓴다. */
	public ReportBean getReport(int reportNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		ReportBean bean = null;

		try {
			con = pool.getConnection();
			sql = REPORT_SQL + " where r.report_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, reportNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = bindReport(rs);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/**
	 * 신고를 처리한다 (ADM-05).
	 *
	 * act :
	 *   hide = 숨기기   게시글은 HIDDEN, 기관은 승인 대기로 되돌린다.
	 *                   매칭 상대는 숨기기가 없다 — 사람을 바로 정지시키면
	 *                   진행 중인 매칭과 대여까지 한꺼번에 끊기기 때문이다.
	 *                   정지는 관리자가 회원 관리(ADM-04)에서 따로 한다.
	 *   warn = 경고     신고당한 쪽에 알림만 남긴다.
	 *   pass = 문제없음 아무것도 바꾸지 않고 처리만 끝낸다.
	 *
	 * 대상 상태 변경 · 알림 · 처리 결과를 한 덩어리로 묶는다. 중간에 끊기면 전부 되돌린다.
	 * 알림은 AlarmMgr 를 쓰지 않고 직접 넣는다. AlarmMgr 는 제 연결을 따로 열어서
	 * 이 트랜잭션 밖으로 빠져나가기 때문이다.
	 */
	public void processReport(int reportNo, String act) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String targetKind = null;
		String ownerId = null;
		int targetNo = 0;
		int reviewProductNo = 0;
		boolean oldAutoCommit = true;
		String result = null;

		// 신고 처리 행위를 내부 상태 코드로 변환 (10월2일21시수정)
		if ("hide".equals(act))      result = "HIDE";
		else if ("warn".equals(act)) result = "WARN";
		else if ("pass".equals(act)) result = "PASS";
		else return;

		try {
			con = pool.getConnection();
			oldAutoCommit = con.getAutoCommit();
			con.setAutoCommit(false);

			/* 1. 아직 처리하지 않은 신고인지 확인하고 잠근다.
			      두 관리자가 같은 신고를 동시에 눌러도 한 번만 처리되게 한다. */
			sql = "select target_kind, target_no from report"
				+ " where report_no = ? and process_result = 'WAIT' for update";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, reportNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				targetKind = rs.getString("target_kind");
				targetNo   = rs.getInt("target_no");
			}
			rs.close();
			rs = null;
			pstmt.close();
			pstmt = null;

			/* 매칭 상대는 숨길 수 없다. 화면에서도 단추를 보여 주지 않지만 여기서도 막는다. */
			if ("HIDE".equals(result) && "LINK".equals(targetKind)) {
				targetKind = null;
			}

			if (targetKind != null) {
				/* 2. 숨기기 — 대상에 따라 뜻이 다르다 */
				if ("HIDE".equals(result)) {
					if ("BOARD".equals(targetKind)) {
						sql = "select r.product_no from board b "
							+ "join rental r on b.rental_no = r.rental_no "
							+ "where b.board_no = ? and b.category = 'REVIEW' "
							+ "and b.status not in ('HIDDEN', 'DELETED')";
						pstmt = con.prepareStatement(sql);
						pstmt.setInt(1, targetNo);
						rs = pstmt.executeQuery();
						if (rs.next()) reviewProductNo = rs.getInt(1);
						rs.close();
						rs = null;
						pstmt.close();
						pstmt = null;

						sql = "update board set status = 'HIDDEN' where board_no = ? and status != 'DELETED'";
					} else {
						sql = "update agency set approve_status = 'PENDING' where agency_no = ?";
					}
					pstmt = con.prepareStatement(sql);
					pstmt.setInt(1, targetNo);
					pstmt.executeUpdate();
					pstmt.close();
					pstmt = null;
				}

				/* 3. 신고당한 쪽을 찾는다. 문제없음이면 알릴 일이 없다. */
				if (!"PASS".equals(result)) {
					if ("BOARD".equals(targetKind)) {
						sql = "select member_id from board where board_no = ?";
					} else if ("AGENCY".equals(targetKind)) {
						sql = "select member_id from agency where agency_no = ?";
					} else {
						sql = "select caregiver_id from care_link where link_no = ?";
					}
					pstmt = con.prepareStatement(sql);
					pstmt.setInt(1, targetNo);
					rs = pstmt.executeQuery();
					if (rs.next()) ownerId = rs.getString(1);
					rs.close();
					rs = null;
					pstmt.close();
					pstmt = null;
				}

				/* 4. 알림을 남긴다 */
				if (ownerId != null) {
					sql = "insert into alarm (member_id, alarm_kind, content, link_url)"
						+ " values (?, 'ADMIN', ?, ?)";
					pstmt = con.prepareStatement(sql);
					pstmt.setString(1, ownerId);
					pstmt.setString(2, alarmContent(result, targetKind));
					pstmt.setString(3, alarmLink(targetKind, targetNo));
					pstmt.executeUpdate();
					pstmt.close();
					pstmt = null;
				}

				/* 5. 처리 결과를 적는다 */
				sql = "update report set process_result = ?, process_date = now()"
					+ " where target_kind = ? and target_no = ? and process_result = 'WAIT'";
				pstmt = con.prepareStatement(sql);
				pstmt.setString(1, result);
				pstmt.setString(2, targetKind);
				pstmt.setInt(3, targetNo);
				pstmt.executeUpdate();
				con.commit();
				if (reviewProductNo > 0) {
					ProductMgr productMgr = new ProductMgr();
					productMgr.updateAvgSatisfaction(reviewProductNo);
				}
			} else {
				con.rollback();
			}
		} catch (Exception e) {
			try { if (con != null) con.rollback(); } catch (Exception e2) {}
			e.printStackTrace();
		} finally {
			try { if (con != null) con.setAutoCommit(oldAutoCommit); } catch (Exception e2) {}
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/** 신고당한 쪽에 보낼 알림 문구. 화면에 글자를 박아 두지 않으려고 여기 모아 둔다. */
	private String alarmContent(String result, String targetKind) {
		if ("HIDE".equals(result)) {
			if ("BOARD".equals(targetKind)) return "작성하신 게시글이 신고 처리되어 비공개로 전환되었습니다.";
			return "신고 처리로 기관 승인이 보류되었습니다. 관리자에게 문의해 주세요.";
		}
		if ("BOARD".equals(targetKind))  return "작성하신 게시글에 신고가 접수되어 관리자 경고가 발송되었습니다.";
		if ("AGENCY".equals(targetKind)) return "기관에 신고가 접수되어 관리자 경고가 발송되었습니다.";
		return "매칭 상대에 대한 신고가 접수되어 관리자 경고가 발송되었습니다.";
	}

	/** 알림을 눌렀을 때 갈 주소. */
	private String alarmLink(String targetKind, int targetNo) {
		if ("BOARD".equals(targetKind))  return "/community/read.jsp?board_no=" + targetNo;
		if ("AGENCY".equals(targetKind)) return "/share/agencyDetail.jsp?agency_no=" + targetNo;
		return "/care/matchDetail.jsp?link_no=" + targetNo;
	}

	/**
	 * 서버의 오늘 날짜를 기준으로 상태 일괄 갱신 (ADM-08).
	 *
	 * 기존 RequestMgr/JobMgr의 만료 조건을 그대로 재사용하며,
	 * 각 SQL은 현재 상태를 조건으로 하므로 여러 번 실행해도 같은 결과를 유지한다.
	 */
	public int[] refreshStatus() {
		// 대여 연체 상태 일괄 갱신 (10월2일21시수정)
		int[] overdueResult = updateOverdueRental();
		int overdueCount = overdueResult[0];
		int gradeAlarmCount = overdueResult[1];

		// 요청서 만료와 진행 중 연결 종료 처리 (10월2일21시수정)
		int requestCount = expireOldRequest();
		closeExpiredCareLink();

		// 만료 요청서의 기존 추천 삭제 (10월2일21시수정)
		RecommendMgr recommendMgr = new RecommendMgr();
		Vector<Integer> requestNos = listExpiredRequestNo();
		for (int i = 0; i < requestNos.size(); i++) {
			recommendMgr.deleteRecommend(requestNos.get(i).intValue());
		}

		// 기간이 지난 구직 공고 만료 처리 (10월2일21시수정)
		int jobCount = expireOldJobPost();

		// 반납 예정일 하루 전 안내 알림 생성 (ADM-08)
		int alarmCount = gradeAlarmCount + createDueSoonRentalAlarms();

		return new int[] { overdueCount, requestCount, jobCount, alarmCount };
	}

	/** 반납 예정일이 내일인 RENTED 대여에 대여 건별 안내 알림을 만들고 성공 건수를 돌려준다. */
	private int createDueSoonRentalAlarms() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AlarmBean> alarms = new Vector<AlarmBean>();
		int insertedCount = 0;

		try {
			con = pool.getConnection();
			// [2026-10-08 수정] 연장 후 변경된 반납 예정일별 알림 중복 판정
			sql = "select r.rental_no, r.member_id, date_format(r.due_date, '%Y-%m-%d')"
				+ " from rental r"
				+ " where r.status = 'RENTED'"
				+ "   and date(r.due_date) = date_add(curdate(), interval 1 day)"
				+ "   and not exists (select 1 from alarm a"
				+ "       where a.member_id = r.member_id"
				+ "         and a.alarm_kind = 'RENTAL'"
				+ "         and (a.link_url = concat('/mypage/index.jsp?tab=rental&rental_no=', r.rental_no,"
				+ "                 '&due_date=', date_format(r.due_date, '%Y-%m-%d'))"
				+ "              or (a.link_url = concat('/mypage/index.jsp?tab=rental&rental_no=', r.rental_no)"
				+ "                  and date(a.reg_date) = date_sub(date(r.due_date), interval 1 day))))"
				+ " order by 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				int rentalNo = rs.getInt(1);
				String dueDate = rs.getString(3);
				AlarmBean bean = new AlarmBean();
				bean.setMemberId(rs.getString(2));
				bean.setAlarmKind("RENTAL");
				bean.setContent("대여하신 물품의 반납 예정일이 내일입니다. 마이페이지에서 대여 내역을 확인해 주세요.");
				bean.setLinkUrl("/mypage/index.jsp?tab=rental&rental_no=" + rentalNo + "&due_date=" + dueDate);
				alarms.addElement(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("반납 예정 알림 대상 조회에 실패했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		AlarmMgr alarmMgr = new AlarmMgr();
		for (int i = 0; i < alarms.size(); i++) {
		    alarmMgr.insertAlarm(alarms.get(i));
		    insertedCount++;
		}
		return insertedCount;
	}

	/** RENTED 상태이면서 반납 예정일이 지난 대여만 연체 처리하고 등급 변경 알림 수를 돌려준다. */
	private int[] updateOverdueRental() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> memberIds = new Vector<String>();
		int changed = 0;
		int gradeAlarmCount = 0;

		try {
			con = pool.getConnection();
			// 연체 대상 회원을 중복 없이 수집 (10월2일21시수정)
			sql = "select distinct member_id from rental"
				+ " where status = 'RENTED' and due_date < curdate() order by 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				memberIds.add(rs.getString(1));
			}
			rs.close();
			pstmt.close();

			// 기한이 지난 RENTED 대여를 OVERDUE로 변경 (10월2일21시수정)
			sql = "update rental set status = 'OVERDUE'"
				+ " where status = 'RENTED' and due_date < curdate()";
			pstmt = con.prepareStatement(sql);
			changed = pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("대여 연체 상태 갱신에 실패했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		if (changed > 0) {
			// 연체 상태 변경 후 회원별 대여 신뢰등급 재산정 연결 (10월2일21시수정)
			RentalMgr rentalMgr = new RentalMgr();
			for (int i = 0; i < memberIds.size(); i++) {
				if (rentalMgr.updateRentGrade(memberIds.get(i))) gradeAlarmCount++;
			}
		}
		return new int[] { changed, gradeAlarmCount };
	}

	/** RequestMgr.expireOld()의 요청서 상태 UPDATE를 그대로 실행하고 변경 건수를 돌려준다. */
	private int expireOldRequest() {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		int changed = 0;

		try {
			con = pool.getConnection();
			sql = "update care_request"
				+ "   set status = 'EXPIRED'"
				+ " where status = 'RECRUIT'"
				+ "   and start_date < curdate()";
			pstmt = con.prepareStatement(sql);
			changed = pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("돌봄 요청서 만료 처리에 실패했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt);
		}
		return changed;
	}

	/** JobMgr.expireOld()의 만료 조건을 그대로 실행하고 변경 건수를 돌려준다. */
	private int expireOldJobPost() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> owners = new Vector<String>();
		int changed = 0;

		try {
			con = pool.getConnection();
			sql = "select distinct member_id from job_post where status = 'OPEN' and end_date < curdate()";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) owners.addElement(rs.getString(1));
			rs.close();
			rs = null;
			pstmt.close();

			if (owners.size() > 0) {
				sql = "update job_post set status = 'EXPIRED' where status = 'OPEN' and end_date < curdate()";
				pstmt = con.prepareStatement(sql);
				changed = pstmt.executeUpdate();
			}
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("구직 공고 만료 처리에 실패했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		// 구직 공고 만료 후 기존 추천 재계산 동작을 유지한다.
		new JobMgr().recalcRecommend(owners);
		return changed;
	}

	/** 만료된 요청서의 진행 중(CHAT/OFFERED) 연결만 닫는다. */
	private void closeExpiredCareLink() {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update care_link set status = 'CLOSED'"
				+ " where status in ('CHAT', 'OFFERED')"
				+ " and request_no in (select request_no from care_request where status = 'EXPIRED')";
			pstmt = con.prepareStatement(sql);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("만료 요청서의 연결 종료에 실패했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 기존 추천 삭제 메서드에 전달할 만료 요청서 번호 조회. */
	private Vector<Integer> listExpiredRequestNo() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<Integer> requestNos = new Vector<Integer>();

		try {
			con = pool.getConnection();
			sql = "select request_no from care_request where status = 'EXPIRED' order by 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) requestNos.addElement(Integer.valueOf(rs.getInt(1)));
		} catch (Exception e) {
			e.printStackTrace();
			throw new IllegalStateException("만료 요청서 추천 결과 조회에 실패했습니다.", e);
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return requestNos;
	}
}
