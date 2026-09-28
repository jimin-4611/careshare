package careshare.common;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.Properties;
import java.util.Vector;

/**
 * 커넥션 풀 — 케어쉐어 공통
 *
 * 수업에서 쓰던 DBConnectionMgr 와 같은 구조다. 바뀐 곳은 아래 세 가지뿐이다.
 *   1) 드라이버가 com.mysql.cj.jdbc.Driver (MySQL 8 용)
 *   2) URL 에 serverTimezone=Asia/Seoul  — 이게 없으면 시간이 UTC 로 들어가서
 *      반납일과 연체 판정이 하루씩 어긋난다. 반드시 둔다.
 *   3) characterEncoding=UTF-8          — 한글이 ??? 로 들어가는 것을 막는다
 *
 * 쓰는 법은 똑같다.
 *   private DBConnectionMgr pool = DBConnectionMgr.getInstance();
 *   con = pool.getConnection();
 *   ... finally 에서 pool.freeConnection(con, pstmt, rs);
 *
 * finally 에서 freeConnection 을 한 군데라도 빠뜨리면 커넥션이 50개까지 차고
 * 그 뒤로는 사이트 전체가 멈춘다. 예외가 나도 반드시 돌려준다.
 */
public class DBConnectionMgr {

	/* ── 각자 환경에 맞게 여기만 고친다 ───────────────────────── */
	private static final String DB_NAME  = "careshare";
	private static final String DB_HOST  = "localhost";
	private static final String DB_PORT  = "3306";
	private static final String DB_USER  = "root";
	private static final String DB_PASS  = "1234";
	/* ───────────────────────────────────────────────────────── */

	private static final String DRIVER = "com.mysql.cj.jdbc.Driver";
	private static final String URL =
		"jdbc:mysql://" + DB_HOST + ":" + DB_PORT + "/" + DB_NAME
		+ "?serverTimezone=Asia/Seoul"
		+ "&characterEncoding=UTF-8"
		+ "&useUnicode=true"
		+ "&allowPublicKeyRetrieval=true"
		+ "&useSSL=false";

	private static final int MAX_COUNT = 50;   // 최대 커넥션 수

	private Vector<ConnectionObject> connections = new Vector<ConnectionObject>(10);
	private static DBConnectionMgr instance = null;

	private DBConnectionMgr() {
		try {
			Class.forName(DRIVER);
		} catch (ClassNotFoundException e) {
			System.out.println("드라이버를 찾지 못했습니다. mysql-connector-j.jar 를 lib 에 넣었는지 확인하세요.");
			e.printStackTrace();
		}
	}

	/** 싱글톤 — 커넥션 풀은 프로그램 전체에 하나만 있어야 한다 */
	public static synchronized DBConnectionMgr getInstance() {
		if (instance == null) {
			instance = new DBConnectionMgr();
		}
		return instance;
	}

	/** 놀고 있는 커넥션을 하나 내준다. 없으면 새로 만든다. */
	public synchronized Connection getConnection() throws SQLException {
		Connection con = null;
		ConnectionObject co = null;

		for (int i = 0; i < connections.size(); i++) {
			co = connections.elementAt(i);
			if (!co.inUse) {
				if (co.con == null || co.con.isClosed()) {
					co.con = createConnection();
				}
				co.inUse = true;
				return co.con;
			}
		}

		if (connections.size() < MAX_COUNT) {
			con = createConnection();
			co = new ConnectionObject(con, true);
			connections.addElement(co);
			return con;
		}

		/* 50개가 전부 쓰이는 중이라면, 어딘가에서 freeConnection 을 빠뜨린 것이다 */
		throw new SQLException("커넥션이 " + MAX_COUNT + "개를 넘었습니다. "
			+ "finally 에서 freeConnection 을 빠뜨린 곳이 없는지 확인하세요.");
	}

	private Connection createConnection() throws SQLException {
		Properties p = new Properties();
		p.put("user", DB_USER);
		p.put("password", DB_PASS);
		return DriverManager.getConnection(URL, p);
	}

	/** 다 쓴 커넥션을 풀에 돌려준다. 닫지 않고 표시만 바꾼다. */
	public synchronized void freeConnection(Connection con) {
		if (con == null) return;
		for (int i = 0; i < connections.size(); i++) {
			ConnectionObject co = connections.elementAt(i);
			if (co.con == con) {
				co.inUse = false;
				break;
			}
		}
	}

	public void freeConnection(Connection con, Statement stmt) {
		try { if (stmt != null) stmt.close(); } catch (SQLException e2) {}
		freeConnection(con);
	}

	public void freeConnection(Connection con, PreparedStatement pstmt) {
		try { if (pstmt != null) pstmt.close(); } catch (SQLException e2) {}
		freeConnection(con);
	}

	public void freeConnection(Connection con, Statement stmt, ResultSet rs) {
		try { if (rs   != null) rs.close();   } catch (SQLException e2) {}
		try { if (stmt != null) stmt.close(); } catch (SQLException e2) {}
		freeConnection(con);
	}

	public void freeConnection(Connection con, PreparedStatement pstmt, ResultSet rs) {
		try { if (rs    != null) rs.close();    } catch (SQLException e2) {}
		try { if (pstmt != null) pstmt.close(); } catch (SQLException e2) {}
		freeConnection(con);
	}

	/** 서버를 내릴 때 전부 닫는다.
	 *  finalize() 라는 이름은 자바 9부터 쓰지 말라고 되어 있어 이름만 바꿨다.
	 *  하는 일은 수업에서 쓰던 것과 같다. */
	public synchronized void closeAll() {
		for (int i = 0; i < connections.size(); i++) {
			ConnectionObject co = connections.elementAt(i);
			try { if (co.con != null) co.con.close(); } catch (SQLException e2) {}
		}
		connections.removeAllElements();
	}

	/** 커넥션 하나와 쓰이는 중인지 여부를 함께 담는다 */
	private class ConnectionObject {
		Connection con;
		boolean inUse;

		ConnectionObject(Connection con, boolean inUse) {
			this.con   = con;
			this.inUse = inUse;
		}
	}
}
