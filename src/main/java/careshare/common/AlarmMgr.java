package careshare.common;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.Vector;

public class AlarmMgr {
	private DBConnectionMgr pool;
	
	public AlarmMgr() {
		pool = DBConnectionMgr.getInstance();
	}
	
	///// 쉐어② 담당 ///////////////////////////////////////////////////
	/**
	 * 회원에게 새로운 알림을 생성
	 */
	public boolean insertAlarm(AlarmBean bean) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		boolean inserted = false;

		try {
			con = pool.getConnection();
			sql = "insert into alarm (member_id, alarm_kind, content, link_url) values (?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, bean.getMemberId());
			pstmt.setString(2, bean.getAlarmKind());
			pstmt.setString(3, bean.getContent());
			pstmt.setString(4, bean.getLinkUrl());
			inserted = pstmt.executeUpdate() == 1;
	
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
		return inserted;
	}
	
	/**
	 * 회원의 알림 목록을 페이징하여 조회
	 * 알림 종류와 읽음 여부에 따라 조회
	 */
	public Vector<AlarmBean> getAlarmList(String memberId, String type, String readYn, int start, int pageSize) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		Vector<AlarmBean> vlist = new Vector<AlarmBean>();

		try {
			con = pool.getConnection();
			String alarmKind = null;

			if ("CARE".equals(type)) {
				alarmKind = "MATCH";
			} else if ("SHARE".equals(type)) {
				alarmKind = "RENTAL";
			} else if ("COMM".equals(type)) {
				alarmKind = "BOARD";
			}

			StringBuilder sql = new StringBuilder();
			sql.append("select * from alarm where member_id = ? ");

			if (alarmKind != null) {
				sql.append("and alarm_kind = ? ");
			}

			if ("N".equals(readYn)) {
				sql.append("and read_yn = ? ");
			}

			sql.append("order by read_yn asc, reg_date desc ");
			sql.append("limit ?, ?");

			pstmt = con.prepareStatement(sql.toString());

			int idx = 1;

			pstmt.setString(idx++, memberId);

			if (alarmKind != null) {
				pstmt.setString(idx++, alarmKind);
			}

			if ("N".equals(readYn)) {
				pstmt.setString(idx++, readYn);
			}
			
			pstmt.setInt(idx++, start);
			pstmt.setInt(idx, pageSize);

			rs = pstmt.executeQuery();

			while (rs.next()) {
				AlarmBean bean = new AlarmBean();

				bean.setAlarmNo(rs.getInt("alarm_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAlarmKind(rs.getString("alarm_kind"));
				bean.setContent(rs.getString("content"));
				bean.setLinkUrl(rs.getString("link_url"));
				bean.setReadYn(rs.getString("read_yn"));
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
	 * 회원의 읽지 않은 알림 개수를 조회
	 */
	public int getUnreadCount(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from alarm where member_id = ? and read_yn = 'N'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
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
	 * 회원의 알림을 읽음 처리
	 */
	public void readAlarm(int alarmNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;
		
		try {
			con = pool.getConnection();
			sql = "update alarm set read_yn = 'Y' where alarm_no = ? and member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, alarmNo);
			pstmt.setString(2, memberId);
			pstmt.executeUpdate();
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/**
	 * 회원의 모든 알림을 읽음 처리
	 */
	public void readAllAlarm(String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "update alarm set read_yn = 'Y' where member_id = ? and read_yn = 'N'";
			pstmt = con.prepareStatement(sql);
			pstmt.setString(1, memberId);
			pstmt.executeUpdate();

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}
	
	/**
	 * 회원의 알림 한 건을 조회
	 */
	public AlarmBean getAlarm(int alarmNo, String memberId) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		AlarmBean bean = null;

		try {
			con = pool.getConnection();
			sql = "select * from alarm where alarm_no = ? and member_id = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, alarmNo);
			pstmt.setString(2, memberId);
			rs = pstmt.executeQuery();

			if (rs.next()) {
				bean = new AlarmBean();

				bean.setAlarmNo(rs.getInt("alarm_no"));
				bean.setMemberId(rs.getString("member_id"));
				bean.setAlarmKind(rs.getString("alarm_kind"));
				bean.setContent(rs.getString("content"));
				bean.setLinkUrl(rs.getString("link_url"));
				bean.setReadYn(rs.getString("read_yn"));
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
	 *  회원의 알림 개수 조회
	 *  알림 종류와 읽음 여부에 따라 조회
	 */
	public int getAlarmCount(String memberId, String type, String readYn) {
		Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    String sql = null;
	    int count = 0;

	    try {
	        con = pool.getConnection();

	        String alarmKind = null;

	        if ("CARE".equals(type)) {
	            alarmKind = "MATCH";
	        } else if ("SHARE".equals(type)) {
	            alarmKind = "RENTAL";
	        } else if ("COMM".equals(type)) {
	            alarmKind = "BOARD";
	        }

	        StringBuilder sb = new StringBuilder();
	        sb.append("select count(*) from alarm where member_id = ? ");

	        if (alarmKind != null) {
	            sb.append("and alarm_kind = ? ");
	        }

	        if ("N".equals(readYn)) {
	            sb.append("and read_yn = ? ");
	        }

	        sql = sb.toString();
	        pstmt = con.prepareStatement(sql);

	        int idx = 1;

	        pstmt.setString(idx++, memberId);

	        if (alarmKind != null) {
	            pstmt.setString(idx++, alarmKind);
	        }

	        if ("N".equals(readYn)) {
	            pstmt.setString(idx, readYn);
	        }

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
	 * 같은 대여 건에 같은 종류의 알림이 이미 생성되었는지 확인
	 */
	public boolean existsRentalAlarm(String memberId, String alarmKind,
	        String linkUrl, String content) {

	    Connection con = null;
	    PreparedStatement pstmt = null;
	    ResultSet rs = null;
	    boolean exists = false;

	    try {
	        con = pool.getConnection();
	        String sql = "select count(*) from alarm where member_id = ? and alarm_kind = ? and link_url = ? and content = ?";
	        pstmt = con.prepareStatement(sql);
	        pstmt.setString(1, memberId);
	        pstmt.setString(2, alarmKind);
	        pstmt.setString(3, linkUrl);
	        pstmt.setString(4, content);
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
