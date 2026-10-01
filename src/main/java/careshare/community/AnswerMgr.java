package careshare.community;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

public class AnswerMgr {

	private DBConnectionMgr pool;

	public AnswerMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	// 질문 게시글 번호로 답변 목록 조회
	public Vector<AnswerBean> getAnswerList(int boardNo) {

		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;

		Vector<AnswerBean> vlist = new Vector<AnswerBean>();

		try {
			con = pool.getConnection();

			String sql = "select * from answer "
					+ "where board_no = ? "
					+ "order by reg_date asc, answer_no asc";

			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, boardNo);

			rs = pstmt.executeQuery();

			while (rs.next()) {

				AnswerBean bean = new AnswerBean();

				bean.setAnswerNo(rs.getInt("answer_no"));
				bean.setBoardNo(rs.getInt("board_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setContent(rs.getString("content"));
				bean.setRefBoardNo(rs.getInt("ref_board_no"));
				bean.setPickYn(rs.getString("pick_yn"));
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
}