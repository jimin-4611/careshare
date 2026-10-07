package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.HashMap;
import java.util.Vector;

/**
 * 화면 안내 문구 — 케어 ① (팀장) 담당
 *
 * 기능 : 관리자가 화면에서 문구를 고친다 (강사님 지시 — 하드코딩 제거)
 * 테이블 : site_text
 *
 * 작성 규칙은 MemberMgr 와 같다.
 * 화면은 PageText 를 거쳐 getPage 로 한 번에 읽고, 고치는 일은 admin/siteTextProc.jsp 가 한다.
 */
public class SiteTextMgr {

	private DBConnectionMgr pool;

	public SiteTextMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/** site_text에 등록된 화면 이름을 중복 없이 읽는다. */
	public Vector<String> listPageKeys() {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<String> vlist = new Vector<String>();

		try {
			con = pool.getConnection();
			sql = "select distinct page_key from site_text order by 1";
			pstmt = con.prepareStatement(sql);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.add(rs.getString("page_key"));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/** 화면 하나의 문구를 관리 목록 순서로 읽는다. */
	public Vector<SiteTextBean> listPageTexts(String pageKey) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<SiteTextBean> vlist = new Vector<SiteTextBean>();

		try {
			con = pool.getConnection();
			sql = "select text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date"
				+ "  from site_text where page_key = ? order by 6, 1";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, pageKey);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				vlist.add(bind(rs));
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return vlist;
	}

	/**
	 * 화면 하나의 문구를 한 번에 읽는다. 열쇠는 text_key.
	 * 문구마다 따로 읽으면 화면 하나에 쿼리가 스무 번 넘게 돈다.
	 * 표가 아직 없거나 DB 가 안 되면 빈 묶음을 돌려준다 (화면은 그 자리를 비운다).
	 */
	public HashMap<String, SiteTextBean> getPage(String pageKey) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		HashMap<String, SiteTextBean> map = new HashMap<String, SiteTextBean>();

		try {
			con = pool.getConnection();
			sql = "select text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date"
			    + "  from site_text where page_key = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, pageKey);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				SiteTextBean bean = bind(rs);
				map.put(bean.getTextKey(), bean);
			}
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return map;
	}

	/** 문구 하나. 없으면 null */
	public SiteTextBean getText(String textKey) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		SiteTextBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date"
			    + "  from site_text where text_key = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, textKey);
			rs = pstmt.executeQuery();
			if (rs.next()) bean = bind(rs);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return bean;
	}

	/** 문구를 고친다. 누가 언제 고쳤는지 같이 남긴다 */
	public void updateText(String textKey, String content, String updId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update site_text set content = ?, upd_id = ?, upd_date = now()"
			    + " where text_key = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, content);
			pstmt.setString(2, updId);
			pstmt.setString(3, textKey);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/**
	 * 표에 없는 문구를 새로 넣는다.
	 * 화면에는 문구 이름이 있는데 DB 에 줄이 없을 때, 관리자가 "(문구 없음)" 을 채우면 여기로 온다.
	 */
	public void insertText(SiteTextBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "insert into site_text (text_key, page_key, label, content, multi_yn, sort_no, upd_id, upd_date)"
			    + " values (?, ?, ?, ?, ?, 99, ?, now())";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getTextKey());
			pstmt.setString(2, bean.getPageKey());
			pstmt.setString(3, bean.getLabel());
			pstmt.setString(4, bean.getContent());
			pstmt.setString(5, bean.getMultiYn());
			pstmt.setString(6, bean.getUpdId());
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/* ResultSet 한 줄을 Bean 으로 옮긴다 */
	private SiteTextBean bind(ResultSet rs) throws Exception {
		SiteTextBean bean = new SiteTextBean();
		bean.setTextKey(rs.getString("text_key"));
		bean.setPageKey(rs.getString("page_key"));
		bean.setLabel(rs.getString("label"));
		bean.setContent(rs.getString("content"));
		bean.setMultiYn(rs.getString("multi_yn"));
		bean.setSortNo(rs.getInt("sort_no"));
		bean.setUpdId(rs.getString("upd_id"));
		bean.setUpdDate(rs.getString("upd_date"));
		return bean;
	}
}
