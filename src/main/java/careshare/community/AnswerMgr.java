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

	/**
	 * 질문 게시글의 답변 목록 조회.
	 * 채택 기능(CMU-08)을 붙일 때 채택 답변이 먼저 보이도록 정렬해 둔다.
	 * 작성자 유형은 member 테이블에서 읽어 화면에 구분 표시한다.
	 */
	public Vector<AnswerBean> getAnswerList(int boardNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AnswerBean> vlist = new Vector<AnswerBean>();

		try {
			con = pool.getConnection();
			sql = "select a.answer_no, a.board_no, a.member_id, a.content, a.ref_board_no, "
					+ "a.pick_yn, a.reg_date, m.name, m.member_type, m.status as member_status "
					+ "from answer a join member m on a.member_id = m.member_id "
					+ "where a.board_no = ? "
					+ "order by 6 desc, 7, 1";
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
				bean.setWriterType(rs.getString("member_type"));
				bean.setWriterName("WITHDRAWN".equals(rs.getString("member_status"))
						? "탈퇴한 회원"
						: ("AGENCY".equals(rs.getString("member_type"))
								? rs.getString("name") : maskName(rs.getString("name"))));

				vlist.addElement(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}

		return vlist;
	}

	/** 질문 게시글에 답변을 등록한다. 채택 여부는 DB 기본값 N으로 저장된다. */
	public void insertAnswer(AnswerBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into answer(board_no, member_id, content) values (?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, bean.getBoardNo());
			pstmt.setString(2, bean.getMemberId());
			pstmt.setString(3, bean.getContent());
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/** 선택한 답변이 해당 질문 글의 답변인지 확인한다. */
	public AnswerBean getAnswer(int answerNo, int boardNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AnswerBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select answer_no, board_no, member_id, content, ref_board_no, pick_yn, reg_date "
					+ "from answer where answer_no = ? and board_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, answerNo);
			pstmt.setInt(2, boardNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new AnswerBean();
				bean.setAnswerNo(rs.getInt("answer_no"));
				bean.setBoardNo(rs.getInt("board_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setContent(rs.getString("content"));
				bean.setRefBoardNo(rs.getInt("ref_board_no"));
				bean.setPickYn(rs.getString("pick_yn"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 답변 댓글의 대상 확인과 상세 화면 복귀에 필요한 답변 한 건을 읽는다. */
	public AnswerBean getAnswer(int answerNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AnswerBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select answer_no, board_no, member_id, content, ref_board_no, pick_yn, reg_date "
					+ "from answer where answer_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, answerNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new AnswerBean();
				bean.setAnswerNo(rs.getInt("answer_no"));
				bean.setBoardNo(rs.getInt("board_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setContent(rs.getString("content"));
				bean.setRefBoardNo(rs.getInt("ref_board_no"));
				bean.setPickYn(rs.getString("pick_yn"));
				bean.setRegDate(rs.getString("reg_date"));
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/**
	 * 답변을 채택하고 질문을 해결 상태로 바꾼다 (CMU-08).
	 * board·answer·caregiver를 같은 트랜잭션으로 갱신해 중간 상태가 남지 않게 한다.
	 */
	public void pickAnswer(int boardNo, int answerNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			con.setAutoCommit(false);

			/* 작성자 본인이고 아직 채택되지 않은 QNA만 먼저 해결 상태로 바꾼다. */
			sql = "update board set pick_answer_no = ?, status = 'SOLVED' "
					+ "where board_no = ? and member_id = ? and category = 'QNA' "
					+ "and pick_answer_no is null and status != 'SOLVED' and status != 'HIDDEN'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, answerNo);
			pstmt.setInt(2, boardNo);
			pstmt.setString(3, memberId);
			if (pstmt.executeUpdate() != 1) {
				con.rollback();
				return;
			}
			pstmt.close();
			pstmt = null;

			/* answer_no가 이 글의 답변이며 아직 미채택일 때만 채택 처리한다. */
			sql = "update answer set pick_yn = 'Y' "
					+ "where answer_no = ? and board_no = ? and pick_yn = 'N'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, answerNo);
			pstmt.setInt(2, boardNo);
			if (pstmt.executeUpdate() != 1) {
				con.rollback();
				return;
			}
			pstmt.close();
			pstmt = null;

			/* 답변 작성자가 돌보미라면 caregiver 행만 1 증가한다. */
			sql = "update caregiver set answer_pick_count = answer_pick_count + 1 "
					+ "where member_id = (select member_id from answer "
					+ "                   where answer_no = ? and board_no = ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, answerNo);
			pstmt.setInt(2, boardNo);
			pstmt.executeUpdate();

			con.commit();
		} catch (Exception e) {
			try {
				if (con != null) con.rollback();
			} catch (Exception e2) {}
			e.printStackTrace();
		} finally {
			try {
				if (con != null) con.setAutoCommit(true);
			} catch (Exception e2) {}
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/** 사람 이름은 가운데를 가리고, 기관명은 호출한 쪽에서 그대로 쓴다. */
	private String maskName(String name) {
		if (name == null || name.length() == 0) return "";
		StringBuffer sb = new StringBuffer();
		sb.append(name.charAt(0));
		for (int i = 1; i < name.length(); i++) sb.append("○");
		return sb.toString();
	}
}
