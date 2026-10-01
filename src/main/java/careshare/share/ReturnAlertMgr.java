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
	public void insertAlert(int productNo, String memberId) {

		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();

			sql = "insert into return_alert "
					+ "(product_no, member_id, done_yn, reg_date) "
					+ "values (?, ?, 'N', now())";

			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, productNo);
			pstmt.setString(2, memberId);

			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
}