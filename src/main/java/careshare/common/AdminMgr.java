package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.care.CaregiverBean;
import careshare.care.JobMgr;
import careshare.care.RecommendMgr;
import careshare.care.RequestMgr;
import careshare.community.BoardBean;
import careshare.community.ReportBean;
import careshare.share.AgencyBean;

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
				+ " where agency_no = ? and approve_status = 'PENDING'";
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

	/** 회원 이용 상태를 정지 또는 해제로만 바꾼다 (ADM-04). */
	public void updateMemberStatus(String memberId, String status) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		if (!"ACTIVE".equals(status) && !"SUSPENDED".equals(status)) {
			return;
		}

		try {
			con = pool.getConnection();
			if ("SUSPENDED".equals(status)) {
				sql = "update member set status = 'SUSPENDED'"
					+ " where member_id = ? and status = 'ACTIVE'";
			} else {
				sql = "update member set status = 'ACTIVE'"
					+ " where member_id = ? and status = 'SUSPENDED'";
			}
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 처리하지 않은 게시글 신고 목록 조회 (ADM-05). */
	public Vector<ReportBean> listReport() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<ReportBean> vlist = new Vector<ReportBean>();

		try {
			con = pool.getConnection();
			sql = "select report_no, board_no, member_id, reason, process_yn, reg_date"
				+ " from report where process_yn = 'N' order by 6 desc, 1 desc";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				ReportBean bean = new ReportBean();
				bean.setReportNo(rs.getInt("report_no"));
				bean.setBoardNo(rs.getInt("board_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setReason(rs.getString("reason"));
				bean.setProcessYn(rs.getString("process_yn"));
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

	/** 신고 처리 전 현재 상태를 확인할 신고 한 건 조회 (ADM-05). */
	public ReportBean getReport(int reportNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		ReportBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select report_no, board_no, member_id, reason, process_yn, reg_date"
				+ " from report where report_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, reportNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = new ReportBean();
				bean.setReportNo(rs.getInt("report_no"));
				bean.setBoardNo(rs.getInt("board_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setReason(rs.getString("reason"));
				bean.setProcessYn(rs.getString("process_yn"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 신고 화면에 보일 게시글의 기본 정보 조회 (BoardMgr에 단건 조회가 없어 ADM-05에서만 사용). */
	public BoardBean getReportBoard(int boardNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		BoardBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select board_no, member_id, category, title, status, reg_date"
				+ " from board where board_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, boardNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				bean = new BoardBean();
				bean.setBoardNo(rs.getInt("board_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setCategory(rs.getString("category"));
				bean.setTitle(rs.getString("title"));
				bean.setStatus(rs.getString("status"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 게시글을 숨기거나 그대로 둔 뒤 신고를 처리 완료한다 (ADM-05). */
	public void processReport(int reportNo, String act) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int boardNo = 0;
		boolean oldAutoCommit = true;

		if (!"hide".equals(act) && !"dismiss".equals(act)) {
			return;
		}

		try {
			con = pool.getConnection();
			oldAutoCommit = con.getAutoCommit();
			con.setAutoCommit(false);

			sql = "select board_no from report where report_no = ? and process_yn = 'N' for update";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, reportNo);
			rs = pstmt.executeQuery();
			if (rs.next()) boardNo = rs.getInt("board_no");
			rs.close();
			rs = null;
			pstmt.close();
			pstmt = null;

			if (boardNo > 0) {
				if ("hide".equals(act)) {
					sql = "update board set status = 'HIDDEN' where board_no = ?";
					pstmt = con.prepareStatement(sql);
					pstmt.setInt(1, boardNo);
					pstmt.executeUpdate();
					pstmt.close();
					pstmt = null;
				}

				sql = "update report set process_yn = 'Y'"
					+ " where report_no = ? and process_yn = 'N'";
				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, reportNo);
				pstmt.executeUpdate();
				con.commit();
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

	/**
	 * 서버의 오늘 날짜를 기준으로 상태 일괄 갱신 (ADM-08).
	 *
	 * 기존 RequestMgr/JobMgr의 만료 조건을 그대로 재사용하며,
	 * 각 SQL은 현재 상태를 조건으로 하므로 여러 번 실행해도 같은 결과를 유지한다.
	 */
	public void refreshStatus() {
		updateOverdueRental();

		RequestMgr requestMgr = new RequestMgr();
		requestMgr.expireOld();
		closeExpiredCareLink();

		RecommendMgr recommendMgr = new RecommendMgr();
		Vector<Integer> requestNos = listExpiredRequestNo();
		for (int i = 0; i < requestNos.size(); i++) {
			recommendMgr.deleteRecommend(requestNos.get(i).intValue());
		}

		JobMgr jobMgr = new JobMgr();
		jobMgr.expireOld();
	}

	/** RENTED 상태이면서 반납 예정일이 지난 대여만 연체 처리한다. */
	private void updateOverdueRental() {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update rental set status = 'OVERDUE'"
				+ " where status = 'RENTED' and due_date < curdate()";
			pstmt = con.prepareStatement(sql);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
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
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return requestNos;
	}
}
