package careshare.share;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;

import careshare.common.DBConnectionMgr;

public class ReturnAlertMgr {

	private DBConnectionMgr pool;

	public ReturnAlertMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	// 같은 제품에 처리되지 않은 반납 알림 신청이 있는지 확인
	public boolean hasAlert(int productNo, String memberId) {

		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean flag = false;

		try {
			con = pool.getConnection();

			sql = "select alert_no from return_alert "
					+ "where product_no = ? "
					+ "and member_id = ? "
					+ "and done_yn = 'N'";

			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);
			pstmt.setString(2, memberId);

			rs = pstmt.executeQuery();

			flag = rs.next();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return flag;
	}

	// 반납 알림 신청
	// 신규 등록 또는 완료된 신청(done_yn='Y')의 재활성화에 성공하면 true를 반환한다.
	// 이미 유효한 신청(done_yn='N')이 있거나 SQL 오류가 발생하면 false를 반환한다.
	public boolean insertAlert(int productNo, String memberId) {

		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		boolean success = false;

		try {
			con = pool.getConnection();

			/*
			 * (product_no, member_id) UNIQUE 키를 이용한 원자적 처리
			 * - 행이 없으면 INSERT
			 * - 완료 행이면 done_yn을 N으로 재활성화
			 * - 유효 행이면 아무것도 변경하지 않아 중복 신청으로 처리
			 */
			sql = "insert into return_alert "
					+ "(product_no, member_id, done_yn, reg_date) "
					+ "values (?, ?, 'N', now()) "
					+ "on duplicate key update "
					+ "reg_date = if(done_yn = 'Y', now(), reg_date), "
					+ "done_yn = if(done_yn = 'Y', 'N', done_yn)";

			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);
			pstmt.setString(2, memberId);

			/* MySQL: INSERT=1, 실제 중복행 UPDATE=2, 변경 없는 중복행=0 */
			int affectedRows = pstmt.executeUpdate();
			success = affectedRows == 1 || affectedRows == 2;

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}

		return success;
	}

	// 본인의 유효한 반납 알림 신청을 취소한다.
	public boolean cancelAlert(int productNo, String memberId) {

		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		boolean success = false;

		try {
			con = pool.getConnection();

			sql = "delete from return_alert "
					+ "where product_no = ? "
					+ "and member_id = ? "
					+ "and done_yn = 'N'";

			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);
			pstmt.setString(2, memberId);

			success = pstmt.executeUpdate() == 1;

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}

		return success;
	}
}
