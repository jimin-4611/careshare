package careshare.community;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.HashMap;
import java.util.Vector;

import careshare.common.DBConnectionMgr;
import careshare.common.UploadFileBean;

/**
 * 게시글 조회 — 커뮤니티 홈(화면 17) · 마이페이지(화면 22)   담당 : 케어 ① (팀장)
 *
 * 지금은 목록을 읽는 메서드만 있다.
 * 글 쓰기·고치기·지우기(화면 20)와 상세 보기(화면 19)는 쉐어 ①·② 가
 * 이 클래스에 이어 붙인다. 같은 board 테이블을 쓰므로 클래스를 따로 만들지 않는다.
 *
 * 게시판 분류는 board_category 표에서 읽는다. 화면에 글자를 박아 두지 않는다.
 *   getCategoryList() 는 화면에 보일 목록, getCategoryMap() 은 코드→이름 표를 준다.
 * 신고로 가려진 글(status = HIDDEN)은 남의 목록에는 나오지 않는다.
 */
public class BoardMgr {

	private DBConnectionMgr pool;

	public BoardMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/* ─────────────────────────────────────────────────────────────
	   목록에서 함께 쓰는 SELECT.
	   답변·댓글·도움됐어요 수와 태그 이름을 한 번에 읽는다.
	   글마다 따로 세러 가면 목록 한 번에 DB 를 수십 번 오가게 된다.

	   ORDER BY 에 쓰는 컬럼 번호
	     9 = reg_date   12 = 답변 수   14 = 도움됐어요 수
	   ───────────────────────────────────────────────────────────── */
	private static final String LIST_SQL =
		  "select b.board_no, b.member_id, b.category, b.title, b.gu, b.status, b.hit,"
		+ "       b.pick_answer_no, b.reg_date,"
		+ "       m.name, m.status as member_status,"
		+ "       (select count(*) from answer a where a.board_no = b.board_no) as answer_cnt,"
		+ "       (select count(*) from comment c"
		+ "         where c.target_kind = 'BOARD' and c.target_no = b.board_no) as comment_cnt,"
		+ "       (select count(*) from helpful h"
		+ "         where h.target_kind = 'BOARD' and h.target_no = b.board_no) as helpful_cnt,"
		+ "       (select group_concat(t.tag_name order by t.sort_no separator ',')"
		+ "          from board_tag bt join tag t on bt.tag_code = t.tag_code"
		+ "         where bt.board_no = b.board_no) as tag_names"
		+ "  from board b join member m on b.member_id = m.member_id";

	/** 도움됐어요를 많이 받은 글 (커뮤니티 홈 "도움이 됐던 글") */
	public Vector<BoardBean> listHot(int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			sql = LIST_SQL
			    + " where b.status != 'HIDDEN'"
			    + " order by 14 desc, 9 desc"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, limit);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 최근 글 (CMU-01) */
	public Vector<BoardBean> listRecent(int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			sql = LIST_SQL
			    + " where b.status != 'HIDDEN'"
			    + " order by 9 desc, 1 desc"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, limit);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 답변을 기다리는 질문 (CMU-09).
	 * 채택된 답변이 없는 질문만 모은다. 답변이 적은 것부터, 같으면 최근 것부터.
	 */
	public Vector<BoardBean> listNoAnswer(int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			sql = LIST_SQL
			    + " where b.status != 'HIDDEN'"
			    + "   and b.category = 'QNA'"
			    + "   and b.pick_answer_no is null"
			    + " order by 12, 9 desc"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, limit);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 내 돌봄 상황에 맞춘 글 (CMU-01).
	 * 아래 둘 중 하나라도 맞는 태그가 붙은 글을 최근 순으로 모은다.
	 *   ① 회원의 관심 태그 (member_option kind = INTEREST_TAG)
	 *   ② 회원의 돌봄 대상에 해당하는 상황 태그 (tag.target_type 이 kind = TARGET 의 값과 같음)
	 * 돌봄 대상이 여럿이면 모두 포함한다. 프로필이 없으면 빈 목록이 나온다.
	 */
	public Vector<BoardBean> listForMember(String memberId, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			sql = LIST_SQL
			    + " where b.status != 'HIDDEN'"
			    + "   and exists (select 1 from board_tag bt join tag t on bt.tag_code = t.tag_code"
			    + "                where bt.board_no = b.board_no"
			    + "                  and (bt.tag_code in (select o.tag_code from member_option o"
			    + "                                        where o.member_id = ? and o.kind = 'INTEREST_TAG')"
			    + "                    or t.target_type in (select o.code_value from member_option o"
			    + "                                          where o.member_id = ? and o.kind = 'TARGET')))"
			    + " order by 9 desc, 1 desc"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.setString(2, memberId);
			pstmt.setInt(3, limit);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 내가 쓴 글 (MYP-05). 가려진 글도 본인에게는 보여 준다. */
	public Vector<BoardBean> listByMember(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			sql = LIST_SQL
			    + " where b.member_id = ?"
			    + " order by 9 desc, 1 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 제목이나 내용에 검색어가 들어간 글 (통합 검색).
	 * 제목에 들어간 글을 먼저, 그다음 도움됐어요 많은 순.
	 */
	public Vector<BoardBean> searchBoard(String keyword, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			/* 16번째 컬럼 = 제목에 들어 있으면 1. ORDER BY 에서 번호로 쓴다 */
			sql = LIST_SQL.replace(" from board b", ", (b.title like ?) as in_title from board b")
			    + " where b.status != 'HIDDEN'"
			    + "   and (b.title like ? or b.content like ?)"
			    + " order by 16 desc, 14 desc, 9 desc"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + keyword + "%");
			pstmt.setString(2, "%" + keyword + "%");
			pstmt.setString(3, "%" + keyword + "%");
			pstmt.setInt(4, limit);
			rs = pstmt.executeQuery();
			while (rs.next()) vlist.addElement(bind(rs));
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** searchBoard 와 같은 조건의 전체 건수 */
	public int countSearch(String keyword) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from board"
			    + " where status != 'HIDDEN' and (title like ? or content like ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, "%" + keyword + "%");
			pstmt.setString(2, "%" + keyword + "%");
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 분류별 글 수. 가려진 글은 세지 않는다. 커뮤니티 홈 위쪽 네 칸에 쓴다. */
	public int countCategory(String category) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from board where category = ? and status != 'HIDDEN'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, category);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/* ─────────────────────────────────────────────────────────────
	   게시글 분류 — board_category 표에서 읽는다.
	   화면에 "질문" 같은 글자를 박아 두면 이름 하나 고치는 데 파일을 여럿 고쳐야 한다.
	   ───────────────────────────────────────────────────────────── */

	/** 화면에 보일 분류 목록. 감춘 것(use_yn = 'N')은 뺀다 */
	public Vector<BoardCategoryBean> getCategoryList() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardCategoryBean> vlist = new Vector<BoardCategoryBean>();

		try {
			con = pool.getConnection();
			sql = "select category, cat_name, cat_desc, use_yn, sort_no "
			    + "from board_category where use_yn = 'Y' order by sort_no";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				BoardCategoryBean bean = new BoardCategoryBean();
				bean.setCategory(rs.getString("category"));
				bean.setCatName(rs.getString("cat_name"));
				bean.setCatDesc(rs.getString("cat_desc"));
				bean.setUseYn(rs.getString("use_yn"));
				bean.setSortNo(rs.getInt("sort_no"));
				vlist.add(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 코드로 이름을 찾는 표.
	 * 목록 화면에서 줄마다 조회하지 않으려고 한 번에 담아 온다.
	 * 감춘 분류도 담는다. 옛 글이 그 분류에 남아 있을 수 있기 때문이다.
	 */
	public HashMap<String, String> getCategoryMap() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		HashMap<String, String> map = new HashMap<String, String>();

		try {
			con = pool.getConnection();
			sql = "select category, cat_name from board_category";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				map.put(rs.getString("category"), rs.getString("cat_name"));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return map;
	}

	/**
	 * 최근 days 일 동안 답변을 많이 쓴 회원.
	 * 탈퇴·정지 회원은 뺀다. 기관은 이름을 그대로, 사람은 가운데를 가려서 담는다.
	 */
	public Vector<AnswerBean> listTopAnswerer(int days, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<AnswerBean> vlist = new Vector<AnswerBean>();

		try {
			con = pool.getConnection();
			sql = "select a.member_id, m.name, m.member_type, count(*) as cnt"
			    + "  from answer a join member m on a.member_id = m.member_id"
			    + " where a.reg_date >= curdate() - interval ? day"
			    + "   and m.status = 'ACTIVE'"
			    + " group by a.member_id, m.name, m.member_type"
			    + " order by 4 desc, 1"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, days);
			pstmt.setInt(2, limit);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				AnswerBean bean = new AnswerBean();
				bean.setMemberId(rs.getString("member_id"));
				bean.setWriterType(rs.getString("member_type"));
				bean.setWriterName("AGENCY".equals(rs.getString("member_type"))
				                   ? rs.getString("name") : maskName(rs.getString("name")));
				bean.setAnswerCount(rs.getInt("cnt"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 내 활동 숫자 (MYP-05). 배열 순서는 아래와 같다.
	 *   [0] 쓴 글   [1] 쓴 답변   [2] 쓴 댓글
	 *   [3] 받은 도움됐어요 (내 글과 내 답변에 달린 것)   [4] 채택된 답변
	 */
	public int[] getActivity(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int[] cnt = new int[5];

		try {
			con = pool.getConnection();
			sql = "select"
			    + " (select count(*) from board   where member_id = ?),"
			    + " (select count(*) from answer  where member_id = ?),"
			    + " (select count(*) from comment where member_id = ?),"
			    + " (select count(*) from helpful h"
			    + "   where (h.target_kind = 'BOARD'"
			    + "          and h.target_no in (select board_no from board where member_id = ?))"
			    + "      or (h.target_kind = 'ANSWER'"
			    + "          and h.target_no in (select answer_no from answer where member_id = ?))),"
			    + " (select count(*) from answer  where member_id = ? and pick_yn = 'Y')";
			pstmt = con.prepareStatement(sql);
			for (int i = 1; i <= 6; i++) pstmt.setString(i, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) {
				for (int i = 0; i < 5; i++) cnt[i] = rs.getInt(i + 1);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return cnt;
	}

	/* ResultSet 한 줄을 Bean 으로 옮긴다. LIST_SQL 로 읽은 줄에만 쓴다. */
	private BoardBean bind(ResultSet rs) throws Exception {
		BoardBean b = new BoardBean();
		b.setBoardNo(rs.getInt("board_no"));
		b.setMemberId(rs.getString("member_id"));
		b.setCategory(rs.getString("category"));
		b.setTitle(rs.getString("title"));
		b.setGu(rs.getString("gu"));
		b.setStatus(rs.getString("status"));
		b.setHit(rs.getInt("hit"));
		b.setPickAnswerNo(rs.getInt("pick_answer_no"));
		b.setRegDate(rs.getString("reg_date"));
		/* 탈퇴한 회원의 글은 남기되 작성자는 "탈퇴한 회원" 으로 보인다 (MEM-07) */
		b.setWriterName("WITHDRAWN".equals(rs.getString("member_status"))
		                ? "탈퇴한 회원" : maskName(rs.getString("name")));
		b.setAnswerCount(rs.getInt("answer_cnt"));
		b.setCommentCount(rs.getInt("comment_cnt"));
		b.setHelpfulCount(rs.getInt("helpful_cnt"));
		b.setTagNames(rs.getString("tag_names"));
		return b;
	}

	/** 이름 가운데를 가린다. 김철수 → 김○○ */
	private String maskName(String name) {
		if (name == null || name.length() == 0) return "";
		StringBuffer sb = new StringBuffer();
		sb.append(name.charAt(0));
		for (int i = 1; i < name.length(); i++) sb.append("○");
		return sb.toString();
	}
	
	/* ─────────────────────────────────────────────────────────────
	   게시글 작성(write.jsp) 쉐어② 담당
	   ───────────────────────────────────────────────────────────── */
	
	/**
	 * 일반 게시글을 등록
	 * 등록 후 생성된 게시글 번호를 BoardBean에 저장
	 */
	public void insertBoard(BoardBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into board(member_id, category, title, content, gu) values (?, ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
			pstmt.setString(1, bean.getMemberId());
			pstmt.setString(2, bean.getCategory());
			pstmt.setString(3, bean.getTitle());
			pstmt.setString(4, bean.getContent());
			pstmt.setString(5, bean.getGu());
			pstmt.executeUpdate();

			rs = pstmt.getGeneratedKeys();

			if (rs.next()) {
				bean.setBoardNo(rs.getInt(1));
			}

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}
	
	/**
	 * 게시글에 선택한 태그를 등록
	 */
	public void insertBoardTags(int boardNo, String[] tagCodes) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into board_tag(board_no, tag_code) values (?, ?)";
			pstmt = con.prepareStatement(sql);

			for (int i = 0; i < tagCodes.length; i++) {
				pstmt.setInt(1, boardNo);
				pstmt.setString(2, tagCodes[i]);
				pstmt.addBatch();
			}

			pstmt.executeBatch();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}
	
	/**
	 * 게시글 사진 정보를 upload_file 테이블에 등록
	 */
	public void insertBoardFile(UploadFileBean bean) {
		Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "insert into upload_file (use_kind, target_no, origin_name, saved_name, file_size) values ('BOARD', ?, ?, ?, ?)";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, bean.getTargetNo());
	        pstmt.setString(2, bean.getOriginName());
	        pstmt.setString(3, bean.getSavedName());
	        pstmt.setInt(4, bean.getFileSize());
	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	}
	
	// 기관별 질문 목록 조회 (쉐어①)
		public Vector<BoardBean> listAgencyQna(int agencyNo) {
			Connection con = null;
			PreparedStatement pstmt = null;
			ResultSet rs = null;
			Vector<BoardBean> vlist = new Vector<BoardBean>();

			try {
				con = pool.getConnection();

				String sql = "select board_no, member_id, category, title, content, "
						+ "status, reg_date, agency_no "
						+ "from board "
						+ "where category = 'QNA' "
						+ "and agency_no = ? "
						+ "and status != 'HIDDEN' "
						+ "order by reg_date desc, board_no desc";

				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, agencyNo);

				rs = pstmt.executeQuery();

				while (rs.next()) {
					BoardBean bean = new BoardBean();

					bean.setBoardNo(rs.getInt("board_no"));
					bean.setMemberId(rs.getString("member_id"));
					bean.setCategory(rs.getString("category"));
					bean.setTitle(rs.getString("title"));
					bean.setContent(rs.getString("content"));
					bean.setStatus(rs.getString("status"));
					bean.setRegDate(rs.getString("reg_date"));
					bean.setAgencyNo(rs.getInt("agency_no"));

					vlist.addElement(bean);
				}

			} catch (Exception e) {
				e.printStackTrace();
			} finally {
				pool.freeConnection(con, pstmt, rs);
			}

			return vlist;
		}
		
		// 기관별 후기 목록 조회 (쉐어①)
		public Vector<BoardBean> listAgencyReview(int agencyNo) {

			Connection con = null;
			PreparedStatement pstmt = null;
			ResultSet rs = null;

			Vector<BoardBean> vlist = new Vector<BoardBean>();

			try {
				con = pool.getConnection();

				String sql =
					"select b.board_no, b.member_id, b.category, b.title, b.content, "
					+ "b.rental_no, b.satisfaction, b.status, b.reg_date "
					+ "from board b "
					+ "join rental r on b.rental_no = r.rental_no "
					+ "join item i on r.item_no = i.item_no "
					+ "join product p on i.product_no = p.product_no "
					+ "where b.category = 'REVIEW' "
					+ "and p.agency_no = ? "
					+ "and b.status != 'HIDDEN' "
					+ "order by b.reg_date desc, b.board_no desc";

				pstmt = con.prepareStatement(sql);
				pstmt.setInt(1, agencyNo);

				rs = pstmt.executeQuery();

				while (rs.next()) {

					BoardBean bean = new BoardBean();

					bean.setBoardNo(rs.getInt("board_no"));
					bean.setMemberId(rs.getString("member_id"));
					bean.setCategory(rs.getString("category"));
					bean.setTitle(rs.getString("title"));
					bean.setContent(rs.getString("content"));
					bean.setRentalNo(rs.getInt("rental_no"));
					bean.setSatisfaction(rs.getInt("satisfaction"));
					bean.setStatus(rs.getString("status"));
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
	 * 수정할 게시글 조회
	 * 게시글 번호와 작성자 ID가 모두 일치하는 경우에만 조회
	 */
	public BoardBean getBoard(int boardNo, String memberId) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    BoardBean bean = null;

	    try {
	        con = pool.getConnection();
	        sql = "select board_no, member_id, category, title, content, gu, status, pick_answer_no, hit, reg_date "
	            + "from board where board_no = ? and member_id = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, boardNo);
	        pstmt.setString(2, memberId);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            bean = new BoardBean();

	            bean.setBoardNo(rs.getInt("board_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setCategory(rs.getString("category"));
	            bean.setTitle(rs.getString("title"));
	            bean.setContent(rs.getString("content"));
	            bean.setGu(rs.getString("gu"));
	            bean.setStatus(rs.getString("status"));
	            bean.setPickAnswerNo(rs.getInt("pick_answer_no"));
	            bean.setHit(rs.getInt("hit"));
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
	 * 게시글 수정
	 * 게시글 번호와 작성자 ID가 일치하는 경우에만 수정
	 */
	public void updateBoard(BoardBean bean) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "update board set category = ?, title = ?, content = ?, gu = ? where board_no = ? and member_id = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, bean.getCategory());
	        pstmt.setString(2, bean.getTitle());
	        pstmt.setString(3, bean.getContent());
	        pstmt.setString(4, bean.getGu());
	        pstmt.setInt(5, bean.getBoardNo());
	        pstmt.setString(6, bean.getMemberId());
	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	}
	
	/**
	 * 게시글에 등록된 태그 코드 조회
	 */
	public Vector<String> getBoardTagCodes(int boardNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<String> vlist = new Vector<String>();

	    try {
	        con = pool.getConnection();
	        sql = "select tag_code from board_tag where board_no = ? order by 1";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, boardNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            vlist.add(rs.getString("tag_code"));
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/**
	 * 게시글에 등록된 태그 연결 삭제
	 */
	public void deleteBoardTags(int boardNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();

	        sql = "delete from board_tag where board_no = ?";

	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, boardNo);

	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	}
	
	/**
	 * 게시글 삭제
	 * 실제 행을 삭제하지 않고 상태를 DELETED로 변경
	 * 게시글 번호와 작성자 ID가 모두 일치해야 처리
	 */
	public void deleteBoard(int boardNo, String memberId) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "update board set status = 'DELETED' where board_no = ? and member_id = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, boardNo);
	        pstmt.setString(2, memberId);
	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	}
	
	/**
	 * 게시글에 등록된 사진 목록 조회
	 */
	public Vector<UploadFileBean> getBoardFiles(int boardNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<UploadFileBean> vlist = new Vector<UploadFileBean>();

	    try {
	        con = pool.getConnection();
	        sql = "select file_no, use_kind, target_no, origin_name, saved_name, file_size, reg_date from upload_file "
	            + "where use_kind = 'BOARD' and target_no = ? order by 1";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, boardNo);
	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            UploadFileBean bean = new UploadFileBean();

	            bean.setFileNo(rs.getInt("file_no"));
	            bean.setUseKind(rs.getString("use_kind"));
	            bean.setTargetNo(rs.getInt("target_no"));
	            bean.setOriginName(rs.getString("origin_name"));
	            bean.setSavedName(rs.getString("saved_name"));
	            bean.setFileSize(rs.getInt("file_size"));
	            bean.setRegDate(rs.getString("reg_date"));

	            vlist.add(bean);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return vlist;
	}
	
	/**
	 * 게시글 사진 번호로 사진 정보 한 건 조회
	 */
	public UploadFileBean getBoardFile(int fileNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    UploadFileBean bean = null;

	    try {
	        con = pool.getConnection();
	        sql = "select file_no, use_kind, target_no, origin_name, saved_name, file_size, reg_date from upload_file "
	            + "where file_no = ? and use_kind = 'BOARD'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, fileNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            bean = new UploadFileBean();

	            bean.setFileNo(rs.getInt("file_no"));
	            bean.setUseKind(rs.getString("use_kind"));
	            bean.setTargetNo(rs.getInt("target_no"));
	            bean.setOriginName(rs.getString("origin_name"));
	            bean.setSavedName(rs.getString("saved_name"));
	            bean.setFileSize(rs.getInt("file_size"));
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
	 * 본인 게시글에 등록된 사진 삭제
	 */
	public void deleteBoardFile(int fileNo, int boardNo, String memberId) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "delete from upload_file where file_no = ? and use_kind = 'BOARD' and target_no = ? and exists "
	            + "(select 1 from board where board_no = ? and member_id = ?)";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, fileNo);
	        pstmt.setInt(2, boardNo);
	        pstmt.setInt(3, boardNo);
	        pstmt.setString(4, memberId);

	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	}
	
	/**
	 * 기관에 등록된 질문 한 건 조회
	 * 해당 기관에 들어온 QNA이며 숨김 상태가 아닌 경우에만 조회
	 */
	public BoardBean getAgencyQna(int boardNo, int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    BoardBean bean = null;

	    try {
	        con = pool.getConnection();
	        sql = "select board_no, member_id, category, title, content, status, reg_date, agency_no "
	            + "from board "
	            + "where board_no = ? and agency_no = ? and category = 'QNA' and status != 'HIDDEN'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, boardNo);
	        pstmt.setInt(2, agencyNo);

	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            bean = new BoardBean();

	            bean.setBoardNo(rs.getInt("board_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setCategory(rs.getString("category"));
	            bean.setTitle(rs.getString("title"));
	            bean.setContent(rs.getString("content"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRegDate(rs.getString("reg_date"));
	            bean.setAgencyNo(rs.getInt("agency_no"));
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return bean;
	}
	
	/**
	 * 기관별 질문 전체 개수 조회
	 */
	public int countAgencyQna(int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int count = 0;

	    try {
	        con = pool.getConnection();
	        sql = "select count(*) from board where category = 'QNA' and agency_no = ? and status != 'HIDDEN'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            count = rs.getInt(1);
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return count;
	}
	
	/**
	 * 기관별 답변이 없는 질문 개수 조회
	 */
	public int countUnansweredAgencyQna(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from board b where b.category = 'QNA' and b.agency_no = ? and b.status != 'HIDDEN' "
					+ "and not exists (select 1 from answer a where a.board_no = b.board_no)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, agencyNo);

			rs = pstmt.executeQuery();

			if (rs.next()) {
				count = rs.getInt(1);
			}

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}
	
	/**
	 * 기간별 질문 목록 페이징 조회
	 */
	public Vector<BoardBean> listAgencyQna(int agencyNo, int start, int cnt) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<BoardBean> vlist = new Vector<BoardBean>();

	    try {
	        con = pool.getConnection();
	        sql = "select board_no, member_id, category, title, content, status, reg_date, agency_no "
		            + "from board "
		            + "where category = 'QNA' and agency_no = ? and status != 'HIDDEN' "
		            + "order by reg_date desc, board_no desc limit ?, ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, agencyNo);
	        pstmt.setInt(2, start);
	        pstmt.setInt(3, cnt);

	        rs = pstmt.executeQuery();

	        while (rs.next()) {
	            BoardBean bean = new BoardBean();

	            bean.setBoardNo(rs.getInt("board_no"));
	            bean.setMemberId(rs.getString("member_id"));
	            bean.setCategory(rs.getString("category"));
	            bean.setTitle(rs.getString("title"));
	            bean.setContent(rs.getString("content"));
	            bean.setStatus(rs.getString("status"));
	            bean.setRegDate(rs.getString("reg_date"));
	            bean.setAgencyNo(rs.getInt("agency_no"));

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