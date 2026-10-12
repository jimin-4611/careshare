package careshare.community;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.HashMap;
import java.util.Vector;

import careshare.common.DBConnectionMgr;
import careshare.common.TagBean;
import careshare.common.TagMgr;
import careshare.common.UploadFileBean;
import careshare.share.ProductMgr;

/**
 * 게시글 조회 — 커뮤니티 홈(화면 17) · 마이페이지(화면 22)   담당 : 케어 ① (팀장)
 *
 * 지금은 목록을 읽는 메서드만 있다.
 * 글 쓰기·고치기·지우기(화면 20)와 상세 보기(화면 19)는 쉐어 ①·② 가
 * 이 클래스에 이어 붙인다. 같은 board 테이블을 쓰므로 클래스를 따로 만들지 않는다.
 *
 * 게시판 분류는 board_category 표에서 읽는다. 화면에 글자를 박아 두지 않는다.
 *   getCategoryList() 는 화면에 보일 목록, getCategoryMap() 은 코드→이름 표를 준다.
 * 신고로 가려진 글(status = HIDDEN)은 남의 목록에는 나오지 않고,
 * 작성자가 지운 글(status = DELETED)은 작성자 본인을 포함해 어디에도 나오지 않는다.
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
			    + " where b.status not in ('HIDDEN', 'DELETED')"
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
			    + " where b.status not in ('HIDDEN', 'DELETED')"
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
			    + " where b.status not in ('HIDDEN', 'DELETED')"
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
			    + " where b.status not in ('HIDDEN', 'DELETED')"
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
			    + " where b.member_id = ? and b.status != 'DELETED'"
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
			    + " where b.status not in ('HIDDEN', 'DELETED')"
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
			    + " where status not in ('HIDDEN', 'DELETED') and (title like ? or content like ?)";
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
			sql = "select count(*) from board where category = ? and status not in ('HIDDEN', 'DELETED')";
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
	 * 게시글 상세 한 건 조회 (화면 19).
	 * 신고로 가려진 글은 작성자 본인에게만 돌려준다.
	 * 분류 이름은 board_category 표를 별도로 읽어 화면에서 바꿔 보여 준다.
	 */
	public BoardBean getBoard(int boardNo, String memberId) {
		return getBoard(boardNo, memberId, false);
	}

	/**
	 * 게시글 상세 한 건 조회 (관리자 숨김 게시글 보기).
	 * 일반 호출은 위의 getBoard(int, String)를 사용하고, 관리자 여부는 화면의 세션 권한을
	 * 확인한 경우에만 true로 전달한다.
	 */
	public BoardBean getBoard(int boardNo, String memberId, boolean admin) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		BoardBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select b.board_no, b.member_id, b.category, b.title, b.content, b.gu, "
				+ "b.rental_no, b.satisfaction, b.agency_no, b.status, b.hit, "
				+ "b.pick_answer_no, b.reg_date, m.name, m.status as member_status, "
				+ "(select group_concat(t.tag_name order by t.sort_no separator ',') "
				+ "   from board_tag bt join tag t on bt.tag_code = t.tag_code "
				+ "  where bt.board_no = b.board_no) as tag_names "
				+ "from board b join member m on b.member_id = m.member_id "
				+ "where b.board_no = ? "
				+ "and b.status != 'DELETED' "
				+ "and (b.status != 'HIDDEN' or b.member_id = ? or ? = 'ADMIN')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, boardNo);
			pstmt.setString(2, memberId);
			pstmt.setString(3, admin ? "ADMIN" : "");
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new BoardBean();
				bean.setBoardNo(rs.getInt("board_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setCategory(rs.getString("category"));
				bean.setTitle(rs.getString("title"));
				bean.setContent(rs.getString("content"));
				bean.setGu(rs.getString("gu"));
				bean.setRentalNo(rs.getInt("rental_no"));
				bean.setSatisfaction(rs.getInt("satisfaction"));
				bean.setAgencyNo(rs.getInt("agency_no"));
				bean.setStatus(rs.getString("status"));
				bean.setHit(rs.getInt("hit"));
				bean.setPickAnswerNo(rs.getInt("pick_answer_no"));
				bean.setRegDate(rs.getString("reg_date"));
				bean.setWriterName("WITHDRAWN".equals(rs.getString("member_status"))
						? "탈퇴한 회원" : maskName(rs.getString("name")));
				bean.setTagNames(rs.getString("tag_names"));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/**
	 * 정상적으로 조회된 게시글의 조회수를 1 증가시킨다.
	 */
	public void increaseHit(int boardNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update board set hit = hit + 1 where board_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, boardNo);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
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
			    + " (select count(*) from board   where member_id = ? and status != 'DELETED'),"
			    + " (select count(*) from answer  where member_id = ?),"
			    + " (select count(*) from comment where member_id = ?),"
			    + " (select count(*) from helpful h"
			    + "   where (h.target_kind = 'BOARD'"
			    + "          and h.target_no in (select board_no from board where member_id = ? and status != 'DELETED'))"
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
		/* 화면에서는 답변과 댓글을 "댓글" 하나로 보여 준다(10월 12일 수정). 질문 글의 부모 댓글은 answer 표에 있으므로
		   댓글 수 = 답변 수 + 글에 단 댓글 수로 센다. 답변 수(answerCount)는 채택·미해결 판단에 그대로 쓴다. */
		b.setCommentCount(rs.getInt("answer_cnt") + rs.getInt("comment_cnt"));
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
			sql = "insert into board(member_id, category, title, content, gu, agency_no, rental_no, satisfaction, status) "
				    + "values (?, ?, ?, ?, ?, ?, ?, ?, case when ? = 'QNA' then 'OPEN' else 'NORMAL' end)";
			pstmt = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
			pstmt.setString(1, bean.getMemberId());
			pstmt.setString(2, bean.getCategory());
			pstmt.setString(3, bean.getTitle());
			pstmt.setString(4, bean.getContent());
			pstmt.setString(5, bean.getGu());
			if (bean.getAgencyNo() > 0) {
				pstmt.setInt(6, bean.getAgencyNo());
			} else {
				pstmt.setNull(6, java.sql.Types.INTEGER);
			}
			
			// 후기 작성인 경우 대여번호와 만족도 저장
			if (bean.getRentalNo() > 0) {
			    pstmt.setInt(7, bean.getRentalNo());
			} else {
			    pstmt.setNull(7, java.sql.Types.INTEGER);
			}

			if (bean.getSatisfaction() >= 1 && bean.getSatisfaction() <= 5) {
			    pstmt.setInt(8, bean.getSatisfaction());
			} else {
			    pstmt.setNull(8, java.sql.Types.INTEGER);
			}
			pstmt.setString(9, bean.getCategory());
			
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

		if ("REVIEW".equals(bean.getCategory()) && bean.getBoardNo() > 0) {
			int productNo = getReviewProductNo(bean.getBoardNo());
			if (productNo > 0) {
				ProductMgr productMgr = new ProductMgr();
				productMgr.updateAvgSatisfaction(productNo);
			}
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
			TagMgr tagMgr = new TagMgr();
			sql = "insert into board_tag(board_no, tag_code) values (?, ?)";
			pstmt = con.prepareStatement(sql);
			int tagCount = 0;

			// 활성 상태인 태그만 게시글에 신규 연결 (10월2일21시수정)
			for (int i = 0; i < tagCodes.length; i++) {
				TagBean tag = tagMgr.getTag(tagCodes[i]);
				if (tag == null || !"Y".equals(tag.getUseYn())) continue;
				pstmt.setInt(1, boardNo);
				pstmt.setString(2, tagCodes[i]);
				pstmt.addBatch();
				tagCount++;
			}

			if (tagCount > 0) pstmt.executeBatch();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}
	
	/**
	 * 게시글 사진 정보를 upload_file 테이블에 등록
	 */
	public boolean insertBoardFile(UploadFileBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		try {
			con = pool.getConnection();
			String sql = "insert into upload_file (use_kind, target_no, origin_name, saved_name, file_size) values ('BOARD', ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, bean.getTargetNo());
			pstmt.setString(2, bean.getOriginName());
			pstmt.setString(3, bean.getSavedName());
			pstmt.setInt(4, bean.getFileSize());
			return pstmt.executeUpdate() == 1;
		} catch (Exception e) {
			e.printStackTrace();
			return false;
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/* ═══════════════════════════════════════════════════════════════
	   게시글 목록 (CMU-02, CMU-03, CMU-11, CMU-12) — 화면 18   담당 : 케어 ②
	   분류 · 태그 · 지역 · 검색(제목/내용/글쓴이/태그) · 정렬을 한 번에 건다.
	   가려진 글(HIDDEN)은 나오지 않고, 고정 글(PINNED = 공지)은 어느 정렬이든 맨 위에 둔다.
	   공지는 분류 조건을 받지 않는다 — 어느 분류 탭을 봐도 공지는 맨 위에 나온다.
	   notice 가 true 이면 공지만 모아서 본다.
	   ═══════════════════════════════════════════════════════════════ */

	/** 목록 조건 where 절. 값은 params 에 순서대로 담는다. field : title / content / writer / tag, 없으면 제목+내용 */
	private String whereBoard(String cat, String tag, String gu, String sort, String field, String keyword,
	                          boolean notice, java.util.List<String> params) {
		String w = " where b.status not in ('HIDDEN', 'DELETED')";
		if (notice) w += " and b.status = 'PINNED'";
		if (cat != null && !"".equals(cat)) { w += " and (b.category = ? or b.status = 'PINNED')"; params.add(cat); }
		if (tag != null && !"".equals(tag)) {
			w += " and exists (select 1 from board_tag x where x.board_no = b.board_no and x.tag_code = ?)";
			params.add(tag);
		}
		if (gu != null && !"".equals(gu)) { w += " and b.gu = ?"; params.add(gu); }
		if ("noans".equals(sort)) w += " and b.category = 'QNA' and b.pick_answer_no is null";
		if (keyword != null && !"".equals(keyword.trim())) {
			String like = "%" + keyword.trim() + "%";
			if ("title".equals(field))        { w += " and b.title like ?"; params.add(like); }
			else if ("content".equals(field)) { w += " and b.content like ?"; params.add(like); }
			else if ("writer".equals(field))  { w += " and m.name like ?"; params.add(like); }
			else if ("tag".equals(field)) {
				w += " and exists (select 1 from board_tag x join tag t on t.tag_code = x.tag_code"
				   + "              where x.board_no = b.board_no and t.tag_name like ?)";
				params.add(like);
			} else { w += " and (b.title like ? or b.content like ?)"; params.add(like); params.add(like); }
		}
		return w;
	}

	/** 조건에 맞는 글 수 */
	public int countBoard(String cat, String tag, String gu, String sort, String field, String keyword) {
		return countBoard(cat, tag, gu, sort, field, keyword, false);
	}

	/** notice 가 true 이면 공지만 센다 */
	public int countBoard(String cat, String tag, String gu, String sort, String field, String keyword, boolean notice) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			java.util.List<String> params = new java.util.ArrayList<String>();
			sql = "select count(*) from board b join member m on b.member_id = m.member_id"
			    + whereBoard(cat, tag, gu, sort, field, keyword, notice, params);
			pstmt = con.prepareStatement(sql);
			for (int i = 0; i < params.size(); i++) pstmt.setString(i + 1, params.get(i));
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/**
	 * 글 목록 한 쪽. sort : new(최신) / helpful(도움됨) / hit(조회) / noans(답변 없는 질문, 답변이 적은 것부터)
	 * 목록에 필요한 답변·댓글·도움됐어요 수와 태그 이름은 LIST_SQL 이 한 번에 읽는다.
	 * 16번째 컬럼 = 고정 글이면 1 (ORDER BY 에서 번호로 쓴다)
	 */
	public Vector<BoardBean> listBoard(String cat, String tag, String gu, String sort, String field, String keyword,
	                                   int start, int cnt) {
		return listBoard(cat, tag, gu, sort, field, keyword, false, start, cnt);
	}

	/** notice 가 true 이면 공지만 가져온다 */
	public Vector<BoardBean> listBoard(String cat, String tag, String gu, String sort, String field, String keyword,
	                                   boolean notice, int start, int cnt) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			java.util.List<String> params = new java.util.ArrayList<String>();
			sql = LIST_SQL.replace(" from board b", ", (b.status = 'PINNED') as pinned from board b")
			    + whereBoard(cat, tag, gu, sort, field, keyword, notice, params);
			if ("helpful".equals(sort))   sql += " order by 16 desc, 14 desc, 9 desc";
			else if ("hit".equals(sort))  sql += " order by 16 desc, 7 desc, 9 desc";
			else if ("noans".equals(sort)) sql += " order by 16 desc, 12, 9 desc";
			else                          sql += " order by 16 desc, 9 desc, 1 desc";
			sql += " limit ?, ?";

			pstmt = con.prepareStatement(sql);
			int k = 1;
			for (int i = 0; i < params.size(); i++) pstmt.setString(k++, params.get(i));
			pstmt.setInt(k++, start);
			pstmt.setInt(k++, cnt);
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
	 * 태그 요약 (CMU-12) — 목록 위쪽에 보여 줄 숫자.
	 *   [0] 그 태그가 붙은 글 수
	 *   [1] 그 태그의 경험이 있는 활동 중 돌보미 수 (상황 태그일 때만 값이 있다)
	 *   [2] 그 태그가 붙은 모집 중인 요청서 수
	 */
	public int[] getTagSummary(String tagCode) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int[] r = new int[3];

		try {
			con = pool.getConnection();
			sql = "select (select count(*) from board_tag bt join board b on b.board_no = bt.board_no"
			    + "         where bt.tag_code = ? and b.status not in ('HIDDEN', 'DELETED')),"
			    + "       (select count(distinct o.member_id) from caregiver_option o join caregiver c on c.member_id = o.member_id"
			    + "         where o.kind = 'EXP' and o.tag_code = ? and c.approve_status = 'APPROVED' and c.active_yn = 'Y'),"
			    + "       (select count(distinct q.request_no) from request_option q join care_request r on r.request_no = q.request_no"
			    + "         where q.kind = 'SITUATION' and q.tag_code = ? and r.status = 'RECRUIT')";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, tagCode);
			pstmt.setString(2, tagCode);
			pstmt.setString(3, tagCode);
			rs = pstmt.executeQuery();
			if (rs.next()) { r[0] = rs.getInt(1); r[1] = rs.getInt(2); r[2] = rs.getInt(3); }
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return r;
	}

	/**
	 * 태그의 인기 물품 (CMU-12, STA-02) — 그 태그가 붙은 인증 후기(대여 건 연결)에서 많이 쓴 제품.
	 * 한 줄은 {품목명, 후기 수, 지금 대여 가능한 실물 수} 이다. 많이 쓴 순으로 limit 개.
	 */
	public Vector<String[]> listTagProduct(String tagCode, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String[]> vlist = new Vector<String[]>();

		try {
			con = pool.getConnection();
			sql = "select p.item_name, count(*) as cnt,"
			    + "       (select count(*) from item i join product p2 on p2.product_no = i.product_no"
			    + "         where p2.item_name = p.item_name and i.status = 'AVAILABLE') as avail"
			    + "  from board_tag bt"
			    + "  join board b on b.board_no = bt.board_no and b.status not in ('HIDDEN', 'DELETED')"
			    + "  join rental r on r.rental_no = b.rental_no"
			    + "  join product p on p.product_no = r.product_no"
			    + " where bt.tag_code = ?"
			    + " group by p.item_name"
			    + " order by 2 desc, 1"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, tagCode);
			pstmt.setInt(2, limit);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.addElement(new String[] { rs.getString(1), String.valueOf(rs.getInt(2)), String.valueOf(rs.getInt(3)) });
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}
	
	// 기관별 질문 목록 조회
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
					+ "and status not in ('HIDDEN', 'DELETED') "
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
	
	// 기관별 후기 목록 조회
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
				+ "join product p on r.product_no = p.product_no "
				+ "where b.category = 'REVIEW' "
				+ "and p.agency_no = ? "
				+ "and b.status not in ('HIDDEN', 'DELETED') "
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

	/** 게시글 또는 답변에 달린 댓글 목록을 등록순으로 조회한다 (CMU-07). */
	public Vector<CommentBean> getCommentList(String targetKind, int targetNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<CommentBean> vlist = new Vector<CommentBean>();

		try {
			con = pool.getConnection();
			sql = "select comment_no, target_kind, target_no, member_id, content, reg_date "
					+ "from comment where target_kind = ? and target_no = ? order by 6, 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, targetKind);
			pstmt.setInt(2, targetNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				CommentBean bean = new CommentBean();
				bean.setCommentNo(rs.getInt("comment_no"));
				bean.setTargetKind(rs.getString("target_kind"));
				bean.setTargetNo(rs.getInt("target_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setContent(rs.getString("content"));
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

	/** 게시글 또는 답변의 도움됐어요 수를 조회한다 (CMU-10). */
	public int getHelpfulCount(String targetKind, int targetNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from helpful where target_kind = ? and target_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, targetKind);
			pstmt.setInt(2, targetNo);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 로그인 회원이 같은 대상에 이미 도움됐어요를 남겼는지 조회한다 (CMU-10). */
	public boolean isHelpful(String targetKind, int targetNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		boolean result = false;

		try {
			con = pool.getConnection();
			sql = "select count(*) from helpful where target_kind = ? and target_no = ? and member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, targetKind);
			pstmt.setInt(2, targetNo);
			pstmt.setString(3, memberId);
			rs = pstmt.executeQuery();
			if (rs.next()) result = rs.getInt(1) > 0;
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return result;
	}

	/** 게시글 또는 답변에 도움됐어요를 한 번 등록한다 */
	public void insertHelpful(String targetKind, int targetNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into helpful(target_kind, target_no, member_id) values (?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, targetKind);
			pstmt.setInt(2, targetNo);
			pstmt.setString(3, memberId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/**
	 * 수정할 게시글 조회
	 * 게시글 번호와 작성자 ID가 모두 일치하는 경우에만 조회
	 */
	public BoardBean getMyBoard(int boardNo, String memberId) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    BoardBean bean = null;

	    try {
	        con = pool.getConnection();
	        sql = "select board_no, member_id, category, title, content, gu, status, pick_answer_no, hit, reg_date "
	            + "from board where board_no = ? and member_id = ? and status != 'DELETED'";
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
	    int productNo = getReviewProductNo(bean.getBoardNo());
	    int updateCount = 0;

	    try {
	        con = pool.getConnection();
	        /* 10월 8일 수정 (팀장)
	           ① gu 는 고치지 않는다. 지역은 "글을 쓴 시점의 작성자 구" 다 (설계서 6.7)
	           ② 분류를 바꾸면 상태를 맞춘다. 질문(QNA)이면 채택 여부로 OPEN / SOLVED, 다른 분류면 NORMAL.
	              숨김 · 삭제 · 공지(PINNED) 상태는 그대로 둔다
	           ③ 대여 후기(REVIEW, rental_no 있음)는 다른 분류로 바꿀 수 없다.
	              바꾸면 후기 쓰기가 다시 열리는데 실제 저장은 유니크 키에 막혀 그 대여 건 후기를 영영 못 쓴다 */
	        sql = "update board set category = ?, title = ?, content = ?, satisfaction = ?,"
	            + "       status = case when status in ('HIDDEN', 'DELETED', 'PINNED') then status"
	            + "                     when ? = 'QNA' then (case when pick_answer_no is null then 'OPEN' else 'SOLVED' end)"
	            + "                     else 'NORMAL' end"
	            + " where board_no = ? and member_id = ?"
	            + "   and not (category = 'REVIEW' and rental_no is not null and ? != 'REVIEW')";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, bean.getCategory());
	        pstmt.setString(2, bean.getTitle());
	        pstmt.setString(3, bean.getContent());
	        
	        // 후기인 경우 만족도 저장, 일반 게시글은 NULL
	        if (bean.getSatisfaction() >= 1 && bean.getSatisfaction() <= 5) {
	            pstmt.setInt(4, bean.getSatisfaction());
	        } else {
	            pstmt.setNull(4, java.sql.Types.INTEGER);
	        }
	        
	        pstmt.setString(5, bean.getCategory());
	        pstmt.setInt(6, bean.getBoardNo());
	        pstmt.setString(7, bean.getMemberId());
	        pstmt.setString(8, bean.getCategory());
	        updateCount = pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }

	    if (updateCount == 1 && productNo > 0) {
	        ProductMgr productMgr = new ProductMgr();
	        productMgr.updateAvgSatisfaction(productNo);
	    }
	}
	
	/**
	 * 공지로 올리거나 내린다 (관리자). 공지 = status 'PINNED', 내리면 'NORMAL'.
	 * 작성자 본인 글만, 그리고 NORMAL ↔ PINNED 사이에서만 바꾼다 — 가려진 글(HIDDEN)·지운 글(DELETED)·
	 * 해결된 질문(SOLVED) 같은 다른 상태는 건드리지 않는다.
	 */
	public void setNotice(int boardNo, String memberId, boolean notice) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "update board set status = ? where board_no = ? and member_id = ? and status in ('NORMAL', 'PINNED')";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, notice ? "PINNED" : "NORMAL");
	        pstmt.setInt(2, boardNo);
	        pstmt.setString(3, memberId);
	        pstmt.executeUpdate();
	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt);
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
	 * 후기 게시글은 재작성할 수 있도록 rental_no를 NULL로 변경
	 * 게시글 번호와 작성자 ID가 모두 일치해야 처리
	 */
	public void deleteBoard(int boardNo, String memberId) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int productNo = getReviewProductNo(boardNo);
	    int updateCount = 0;

	    try {
	        con = pool.getConnection();
	        sql = "update board set status = 'DELETED', rental_no = case when category = 'REVIEW' then null else rental_no end "
	        	    + "where board_no = ? and member_id = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, boardNo);
	        pstmt.setString(2, memberId);
	        updateCount = pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }

	    if (updateCount == 1 && productNo > 0) {
	        ProductMgr productMgr = new ProductMgr();
	        productMgr.updateAvgSatisfaction(productNo);
	    }
	}

	/**
	 * 후기 게시글에 연결된 제품 번호를 조회한다.
	 */
	private int getReviewProductNo(int boardNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int productNo = 0;

		try {
			con = pool.getConnection();
			sql = "select r.product_no from board b "
					+ "join rental r on b.rental_no = r.rental_no "
					+ "where b.board_no = ? and b.category = 'REVIEW'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, boardNo);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				productNo = rs.getInt(1);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return productNo;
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
	            + "where board_no = ? and agency_no = ? and category = 'QNA' and status not in ('HIDDEN', 'DELETED')";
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
	        sql = "select count(*) from board where category = 'QNA' and agency_no = ? and status not in ('HIDDEN', 'DELETED')";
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
			sql = "select count(*) from board b where b.category = 'QNA' and b.agency_no = ? and b.status not in ('HIDDEN', 'DELETED') "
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
	 * 기관별 질문 목록 페이징 조회
	 */
	public Vector<BoardBean> listAgencyQnaPage(int agencyNo, int start, int cnt) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    Vector<BoardBean> vlist = new Vector<BoardBean>();

	    try {
	        con = pool.getConnection();
	        sql = "select board_no, member_id, category, title, content, status, reg_date, agency_no "
		            + "from board "
		            + "where category = 'QNA' and agency_no = ? and status not in ('HIDDEN', 'DELETED') "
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
	
	/**
	 * 기관별 후기 전체 개수 조회
	 */
	public int countAgencyReview(int agencyNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from board b "
					+ "join rental r on b.rental_no = r.rental_no "
					+ "join product p on r.product_no = p.product_no "
					+ "where b.category = 'REVIEW' and p.agency_no = ? and b.status not in ('HIDDEN', 'DELETED')";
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
	 * 기관별 후기 목록 페이징 조회
	 */
	public Vector<BoardBean> listAgencyReviewPage(int agencyNo, int start, int cnt) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<BoardBean> vlist = new Vector<BoardBean>();

		try {
			con = pool.getConnection();
			sql = "select b.board_no, b.member_id, b.category, b.title, b.content, "
			        + "b.rental_no, b.satisfaction, b.status, b.reg_date, "
			        + "(select group_concat(t.tag_name order by t.sort_no separator ',') "
			        + " from board_tag bt join tag t on bt.tag_code = t.tag_code "
			        + " where bt.board_no = b.board_no) as tag_names "
			        + "from board b "
			        + "join rental r on b.rental_no = r.rental_no "
			        + "join product p on r.product_no = p.product_no "
			        + "where b.category = 'REVIEW' "
			        + "and p.agency_no = ? "
			        + "and b.status not in ('HIDDEN', 'DELETED') "
			        + "order by b.reg_date desc, b.board_no desc limit ?, ?";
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
				bean.setRentalNo(rs.getInt("rental_no"));
				bean.setSatisfaction(rs.getInt("satisfaction"));
				bean.setStatus(rs.getString("status"));
				bean.setRegDate(rs.getString("reg_date"));
				bean.setTagNames(rs.getString("tag_names"));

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
	 * 후기 댓글 등록
	 */
	public void insertComment(CommentBean bean) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;

	    try {
	        con = pool.getConnection();
	        sql = "insert into comment(target_kind, target_no, member_id, content) values (?, ?, ?, ?)";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, bean.getTargetKind());
	        pstmt.setInt(2, bean.getTargetNo());
	        pstmt.setString(3, bean.getMemberId());
	        pstmt.setString(4, bean.getContent());
	        pstmt.executeUpdate();

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	}

	/** 본인 댓글만 댓글 번호와 작성자 ID로 삭제한다  */
	public void deleteComment(int commentNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "delete from comment where comment_no = ? and member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, commentNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}
	
	/**
	 * 기관에 등록된 후기 한 건 조회
	 */
	public BoardBean getAgencyReview(int boardNo, int agencyNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    BoardBean bean = null;

	    try {
	        con = pool.getConnection();
	        sql = "select b.board_no, b.member_id, b.category, b.title, b.content, b.rental_no, b.satisfaction, b.status, b.reg_date "
	                + "from board b "
	                + "join rental r on b.rental_no = r.rental_no "
	                + "join product p on r.product_no = p.product_no "
	                + "where b.board_no = ? and p.agency_no = ? and b.category = 'REVIEW' and b.status not in ('HIDDEN', 'DELETED')";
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
	            bean.setRentalNo(rs.getInt("rental_no"));
	            bean.setSatisfaction(rs.getInt("satisfaction"));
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
	/**
	 * 해당 대여 건에 이미 작성된 후기가 있는지 확인
	 */
	public boolean existsReview(int rentalNo) {
	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    boolean exists = false;

	    try {
	        con = pool.getConnection();
	        sql = "select count(*) from board where rental_no=? and category='REVIEW' and status != 'DELETED'";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setInt(1, rentalNo);
	        rs = pstmt.executeQuery();

	        if (rs.next()) {
	            exists = rs.getInt(1) > 0;
	        }

	    } catch (Exception e) {
	        e.printStackTrace();
	    } finally {
	        pool.freeConnection(con, pstmt, rs);
	    }
	    return exists;
	}
}
