package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

/**
 * tag — 태그
 *
 * 태그는 케어·쉐어·커뮤니티 세 영역을 잇는 자리다.
 * 같은 "치매 초기" 태그가 요청서에도, 돌보미 경험에도, 게시글에도 붙는다.
 *
 * 태그는 두 종류다.
 *   SITUATION  상황 태그 — 치매 초기, 거동 불편 같은 것
 *   ITEM       물품 태그 — 휠체어, 전동침대 같은 것
 *
 * 회원은 태그를 만들 수 없다. 관리자만 추가한다 (ADM-06).
 * 지운 태그는 줄을 지우지 않고 use_yn 을 N 으로 바꾼다.
 * 이미 그 태그를 쓴 글과 요청서가 있기 때문이다.
 */
public class TagMgr {

	private DBConnectionMgr pool;

	public TagMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/**
	 * 종류별 태그 목록. 쓰고 있는 것만 표시 순서대로 돌려준다.
	 * kind 는 SITUATION 또는 ITEM 이다.
	 */
	public Vector<TagBean> listTag(String kind) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<TagBean> vlist = new Vector<TagBean>();

		try {
			con = pool.getConnection();
			sql = "select tag_code, tag_name, tag_kind, target_type, keywords, sort_no"
			    + "  from tag"
			    + " where tag_kind = ? and use_yn = 'Y'"
			    + " order by sort_no, tag_code";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, kind);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				TagBean bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(rs.getString("tag_name"));
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setKeywords(rs.getString("keywords"));
				bean.setSortNo(rs.getInt("sort_no"));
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
	 * 돌봄 대상에 맞는 상황 태그만 돌려준다.
	 * 어르신을 고른 사람에게 "이유식 시작" 을 보여 줄 까닭이 없다.
	 * target_type 이 비어 있는 태그는 대상을 가리지 않으므로 늘 함께 나온다.
	 */
	public Vector<TagBean> listTag(String kind, String targetType) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<TagBean> vlist = new Vector<TagBean>();

		try {
			con = pool.getConnection();
			sql = "select tag_code, tag_name, tag_kind, target_type, keywords, sort_no"
			    + "  from tag"
			    + " where tag_kind = ? and use_yn = 'Y'"
			    + "   and (target_type is null or target_type = ?)"
			    + " order by sort_no, tag_code";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, kind);
			pstmt.setString(2, targetType);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				TagBean bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(rs.getString("tag_name"));
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setKeywords(rs.getString("keywords"));
				bean.setSortNo(rs.getInt("sort_no"));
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
	 * 검색어에 맞는 태그를 찾는다 (통합 검색).
	 * 요청서 작성 화면의 상황 태그 자동 제안(MAT-02)과 같은 단어 사전(keywords)을 쓴다.
	 * 아래 셋 중 하나라도 맞으면 그 태그를 돌려준다.
	 *   ① 태그 이름에 검색어가 들어 있다          예) "휠" → 휠체어 사용
	 *   ② 검색어 안에 태그 이름이나 사전 단어가 있다 예) "밤에 잠을 안 주무세요" → 수면 문제
	 *   ③ 사전 단어에 검색어가 들어 있다 (두 글자 이상일 때만)
	 * 단어를 쉼표로 나눠 비교해야 하므로 SQL 이 아니라 자바에서 맞춰 본다.
	 * 태그는 수십 개뿐이라 전부 읽어도 가볍다.
	 * useCount 에 그 태그가 붙은 게시글 수가 들어간다.
	 */
	public Vector<TagBean> matchTag(String text) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<TagBean> vlist = new Vector<TagBean>();

		if (text == null || "".equals(text.trim())) return vlist;
		String q = text.trim();

		try {
			con = pool.getConnection();
			sql = "select t.tag_code, t.tag_name, t.tag_kind, t.target_type, t.keywords, t.sort_no,"
			    + "       (select count(*) from board_tag b join board d on d.board_no = b.board_no"
			    + "         where b.tag_code = t.tag_code and d.status not in ('HIDDEN', 'DELETED')) as cnt"   // 숨김 · 삭제 글은 세지 않는다 (10월 8일)
			    + "  from tag t"
			    + " where t.use_yn = 'Y'"
			    + " order by 3 desc, 6, 1";                    // 상황 태그(SITUATION)를 물품 태그보다 앞에
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				String name = rs.getString("tag_name");
				boolean hit = name.contains(q) || q.contains(name);

				String kw = rs.getString("keywords");
				if (!hit && kw != null) {
					String[] ws = kw.split(",");
					for (int i = 0; i < ws.length && !hit; i++) {
						String w = ws[i].trim();
						if (w.length() == 0) continue;
						if (q.contains(w) || (q.length() >= 2 && w.contains(q))) hit = true;
					}
				}
				if (!hit) continue;

				TagBean bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(name);
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setSortNo(rs.getInt("sort_no"));
				bean.setUseCount(rs.getInt("cnt"));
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
	 * 글이 많이 달린 상황 태그부터 돌려준다. 메인 화면과 커뮤니티 홈에서 쓴다.
	 * 글이 하나도 없는 태그도 뒤쪽에 나온다. 그래야 새 태그가 묻히지 않는다.
	 * useCount 에 그 태그의 게시글 수가 들어간다.
	 */
	public Vector<TagBean> listPopularTag(int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<TagBean> vlist = new Vector<TagBean>();

		try {
			con = pool.getConnection();
			sql = "select t.tag_code, t.tag_name, t.tag_kind, t.target_type, t.sort_no,"
			    + "       count(d.board_no) cnt"
			    + "  from tag t left join board_tag b on t.tag_code = b.tag_code"
			    + "  left join board d on d.board_no = b.board_no and d.status not in ('HIDDEN', 'DELETED')"   // 숨김 · 삭제 글은 세지 않는다 (10월 8일)
			    + " where t.tag_kind = 'SITUATION' and t.use_yn = 'Y'"
			    + " group by t.tag_code, t.tag_name, t.tag_kind, t.target_type, t.sort_no"
			    + " order by cnt desc, t.sort_no"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, limit);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				TagBean bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(rs.getString("tag_name"));
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setSortNo(rs.getInt("sort_no"));
				bean.setUseCount(rs.getInt("cnt"));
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
	 * 상황 태그와 그 태그가 붙은 모집 중인 요청서 수를 함께 돌려준다.
	 * 돌봄 찾기 홈(화면 4)의 "상황으로 찾아보기" 에서 쓴다.
	 *
	 * listPopularTag 와 달리 요청이 하나도 없는 태그는 빼고 준다.
	 * 눌러도 빈 목록이 나오는 태그를 보여 줄 까닭이 없기 때문이다.
	 * useCount 에 그 태그가 붙은 모집 중인 요청서 수가 들어간다.
	 */
	public Vector<TagBean> listTagWithOpenCount(int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<TagBean> vlist = new Vector<TagBean>();

		try {
			con = pool.getConnection();
			sql = "select t.tag_code, t.tag_name, t.tag_kind, t.target_type, t.sort_no,"
			    + "       count(*) cnt"
			    + "  from tag t"
			    + "  join request_option o"
			    + "    on o.tag_code = t.tag_code and o.kind = 'SITUATION'"
			    + "  join care_request r"
			    + "    on r.request_no = o.request_no and r.status = 'RECRUIT'"
			    + " where t.tag_kind = 'SITUATION' and t.use_yn = 'Y'"
			    + " group by t.tag_code, t.tag_name, t.tag_kind, t.target_type, t.sort_no"
			    + " order by cnt desc, t.sort_no"
			    + " limit ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, limit);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				TagBean bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(rs.getString("tag_name"));
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setSortNo(rs.getInt("sort_no"));
				bean.setUseCount(rs.getInt("cnt"));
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
	 * 태그 하나를 읽는다. 목록 화면에서 "#치매 초기 글 모음" 처럼 제목에 쓴다.
	 * 없는 코드면 null 을 돌려준다.
	 */
	public TagBean getTag(String tagCode) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		TagBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no"
			    + "  from tag where tag_code = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, tagCode);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(rs.getString("tag_name"));
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setKeywords(rs.getString("keywords"));
				bean.setUseYn(rs.getString("use_yn"));
				bean.setSortNo(rs.getInt("sort_no"));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 관리자 태그 전체 수 조회 (ADM-06 페이징). */
	public int countAllTag() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from tag";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	/** 관리자가 사용·미사용 태그를 모두 확인할 때 쓰는 목록 (ADM-06). */
	public Vector<TagBean> listAllTag() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<TagBean> vlist = new Vector<TagBean>();

		try {
			con = pool.getConnection();
			sql = "select tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no"
				+ " from tag order by 7, 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				TagBean bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(rs.getString("tag_name"));
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setKeywords(rs.getString("keywords"));
				bean.setUseYn(rs.getString("use_yn"));
				bean.setSortNo(rs.getInt("sort_no"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 관리자가 사용·미사용 태그를 페이지 범위로 확인할 때 쓰는 목록 (ADM-06 페이징). */
	public Vector<TagBean> listAllTag(int start, int count) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<TagBean> vlist = new Vector<TagBean>();

		try {
			con = pool.getConnection();
			sql = "select tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no"
				+ " from tag order by 7, 1 limit ?, ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, start);
			pstmt.setInt(2, count);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				TagBean bean = new TagBean();
				bean.setTagCode(rs.getString("tag_code"));
				bean.setTagName(rs.getString("tag_name"));
				bean.setTagKind(rs.getString("tag_kind"));
				bean.setTargetType(rs.getString("target_type"));
				bean.setKeywords(rs.getString("keywords"));
				bean.setUseYn(rs.getString("use_yn"));
				bean.setSortNo(rs.getInt("sort_no"));
				vlist.addElement(bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 새 태그를 등록한다. 태그 코드는 AUTO_INCREMENT가 아닌 관리 입력값이다 (ADM-06). */
	public void insertTag(TagBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into tag (tag_code, tag_name, tag_kind, target_type, keywords, use_yn, sort_no)"
				+ " values (?, ?, ?, ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getTagCode());
			pstmt.setString(2, bean.getTagName());
			pstmt.setString(3, bean.getTagKind());
			pstmt.setString(4, bean.getTargetType());
			pstmt.setString(5, bean.getKeywords());
			pstmt.setString(6, bean.getUseYn());
			pstmt.setInt(7, bean.getSortNo());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 태그 코드는 바꾸지 않고 관리자 편집 항목만 수정한다 (ADM-06). */
	public void updateTag(TagBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update tag set tag_name = ?, tag_kind = ?, target_type = ?, keywords = ?, sort_no = ?"
				+ " where tag_code = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getTagName());
			pstmt.setString(2, bean.getTagKind());
			pstmt.setString(3, bean.getTargetType());
			pstmt.setString(4, bean.getKeywords());
			pstmt.setInt(5, bean.getSortNo());
			pstmt.setString(6, bean.getTagCode());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/** 태그를 삭제하지 않고 신규 선택 여부만 전환한다 (ADM-06). */
	public void updateTagUseYn(String tagCode, String useYn) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		if (!"Y".equals(useYn) && !"N".equals(useYn)) return;

		try {
			con = pool.getConnection();
			sql = "update tag set use_yn = ? where tag_code = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, useYn);
			pstmt.setString(2, tagCode);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 상황 설명에서 상황 태그를 골라 준다 (MAT-02).
	 *
	 * tag.keywords 에 "퇴원,수술 후,재활" 처럼 단어를 쉼표로 적어 두었다.
	 * 그 단어가 글 안에 하나라도 들어 있으면 그 태그를 제안한다.
	 * 단어 목록은 관리자가 고칠 수 있으므로(ADM-06) 자바에 박아 두지 않는다.
	 *
	 * 고르는 것은 사람이다. 제안일 뿐이므로 틀려도 화면에서 빼면 된다.
	 *
	 * @param situation 보호자가 적은 상황 설명
	 * @param targetType 돌봄 대상. null 이면 대상을 가리지 않는다
	 */
	public Vector<TagBean> suggestTag(String situation, String targetType) {
		Vector<TagBean> hit = new Vector<TagBean>();
		if (situation == null || "".equals(situation.trim())) return hit;

		/* 붙여 쓴 글과 띄어 쓴 글을 함께 찾으려고 공백을 없앤 것도 만들어 둔다.
		   "수술 후" 와 "수술후" 를 둘 다 찾기 위해서다. */
		String text = situation;
		String flat = situation.replace(" ", "");

		Vector<TagBean> all = listTag("SITUATION",
		                              targetType == null ? "" : targetType);
		/* targetType 을 빈 문자열로 주면 target_type 이 비어 있는 태그만 나온다.
		   대상을 모르는 경우에는 전체를 봐야 하므로 다시 읽는다. */
		if (targetType == null) all = listTag("SITUATION");

		for (int i = 0; i < all.size(); i++) {
			TagBean bean = all.get(i);
			String keywords = bean.getKeywords();
			if (keywords == null || "".equals(keywords)) continue;

			String[] words = keywords.split(",");
			for (int k = 0; k < words.length; k++) {
				String w = words[k].trim();
				if ("".equals(w)) continue;
				if (text.indexOf(w) >= 0 || flat.indexOf(w.replace(" ", "")) >= 0) {
					hit.addElement(bean);
					break;                       // 한 태그는 한 번만 담는다
				}
			}
		}
		return hit;
	}
}
