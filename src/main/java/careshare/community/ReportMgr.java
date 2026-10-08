package careshare.community;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

import careshare.common.DBConnectionMgr;

/**
 * 신고 등록 (CMU-15). 관리자 쪽 목록 · 처리는 AdminMgr 가 맡는다.
 * report 는 대상이 세 표(board · agency · care_link)로 갈려서 외래키가 없다.
 * DB 가 막아 주지 않으므로 저장하기 전에 여기서 대상을 직접 확인한다.
 */
public class ReportMgr {

	/** 신고할 수 있다 */
	public static final int OK = 0;
	/** 없는 대상이거나 신고할 수 없는 상태(숨김·지운 글 · 승인 안 된 기관) */
	public static final int NO_TARGET = 1;
	/** 본인 글이거나, 매칭의 보호자가 아니다 */
	public static final int NOT_ALLOWED = 2;
	/** 이미 신고했다 (uq_report_target) */
	public static final int DUPLICATE = 3;

	private DBConnectionMgr pool;

	public ReportMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/** 신고 대상 종류가 세 가지 중 하나인지 */
	public static boolean isKind(String kind) {
		return "BOARD".equals(kind) || "AGENCY".equals(kind) || "LINK".equals(kind);
	}

	/**
	 * 이 회원이 이 대상을 신고할 수 있는지 확인한다.
	 *  BOARD  : 공개된 글이고 본인 글이 아닐 것
	 *  AGENCY : 승인된 기관일 것
	 *  LINK   : 그 매칭의 보호자(요청서를 쓴 회원)만. care_link 에는 보호자 칸이 없어 요청서를 타고 간다
	 * 이미 신고했는지도 본다. 결과는 OK / NO_TARGET / NOT_ALLOWED / DUPLICATE.
	 */
	public int check(String kind, int targetNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int result = NO_TARGET;

		if (!isKind(kind) || targetNo <= 0 || memberId == null) return NO_TARGET;

		try {
			con = pool.getConnection();

			if ("BOARD".equals(kind)) {
				sql = "select member_id, status from board where board_no = ?";
			} else if ("AGENCY".equals(kind)) {
				sql = "select approve_status from agency where agency_no = ?";
			} else {
				sql = "select cr.member_id from care_link l"
				    + "  join care_request cr on cr.request_no = l.request_no"
				    + " where l.link_no = ?";
			}
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, targetNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				if ("BOARD".equals(kind)) {
					String status = rs.getString("status");
					if ("HIDDEN".equals(status) || "DELETED".equals(status)) result = NO_TARGET;
					else if (memberId.equals(rs.getString("member_id"))) result = NOT_ALLOWED;
					else result = OK;
				} else if ("AGENCY".equals(kind)) {
					result = "APPROVED".equals(rs.getString("approve_status")) ? OK : NO_TARGET;
				} else {
					result = memberId.equals(rs.getString("member_id")) ? OK : NOT_ALLOWED;
				}
			}
			pool.freeConnection(con, pstmt, rs);
			con = null;

			if (result == OK && isReported(kind, targetNo, memberId)) result = DUPLICATE;
		} catch (Exception e2) {
			e2.printStackTrace();
			result = NO_TARGET;
		} finally {
			if (con != null) pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 같은 사람이 같은 대상을 이미 신고했는지 */
	public boolean isReported(String kind, int targetNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean reported = false;

		try {
			con = pool.getConnection();
			sql = "select count(*) from report where target_kind = ? and target_no = ? and member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, kind);
			pstmt.setInt(2, targetNo);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) reported = rs.getInt(1) > 0;
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return reported;
	}

	/** 신고 화면에 보여 줄 대상 이름 : 게시글 제목 · 기관 이름 · "○○○ 돌보미" (이름은 성만 보인다) */
	public String getTargetName(String kind, int targetNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String name = null;

		if (!isKind(kind)) return null;

		try {
			con = pool.getConnection();
			if ("BOARD".equals(kind)) {
				sql = "select title from board where board_no = ? and status not in ('HIDDEN', 'DELETED')";
			} else if ("AGENCY".equals(kind)) {
				sql = "select agency_name from agency where agency_no = ?";
			} else {
				sql = "select m.name from care_link l join member m on m.member_id = l.caregiver_id"
				    + " where l.link_no = ?";
			}
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, targetNo);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				name = rs.getString(1);
				if ("LINK".equals(kind)) {
					name = (name == null || name.length() == 0) ? "돌보미" : name.substring(0, 1) + "○○ 돌보미";
				}
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return name;
	}

	/**
	 * 신고를 저장한다. process_result · reg_date 는 기본값(WAIT · 지금)이 들어간다.
	 * check() 를 통과한 뒤에 부른다. 저장되면 true, 실패하거나 이미 신고한 대상이면 false.
	 */
	public boolean insertReport(String kind, int targetNo, String memberId, String reason) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		boolean saved = false;

		try {
			con = pool.getConnection();
			sql = "insert into report (target_kind, target_no, member_id, reason) values (?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, kind);
			pstmt.setInt(2, targetNo);
			pstmt.setString(3, memberId);
			pstmt.setString(4, reason);
			saved = pstmt.executeUpdate() == 1;
		} catch (Exception e2) {
			e2.printStackTrace();       // 같은 신고를 동시에 두 번 누르면 uq_report_target 에서 여기로 온다
		} finally {
			pool.freeConnection(con, pstmt);
		}
		return saved;
	}
}
