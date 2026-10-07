package careshare.care;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Time;
import java.sql.Date;
import java.util.Vector;

import careshare.common.DBConnectionMgr;

/**
 * 돌보미 추천 (MAT-04 · CGV-04)
 *
 * 기능 설계서 3.6 의 두 단계를 그대로 옮긴 것이다.
 *   1단계 후보 필터링 — SQL 의 WHERE 로 거른다
 *   2단계 점수 계산   — 자바에서 계산한다
 *
 * 점수 계산을 SQL 한 방으로 짜면 3중 서브쿼리가 되어 오류가 났을 때
 * 어디가 틀렸는지 찾기 어렵다. 1단계에서 후보가 수십~수백 명으로 줄므로
 * 자바에서 계산해도 충분히 빠르고, 한 줄씩 찍어보며 확인할 수 있다.
 *
 * 배점 : 일정 30 · 업무 25 · 상황 경험 15 · 평점 15 · 신뢰와 응답 15
 *
 * 일정은 구직 공고가 있으면 공고의 일정, 없으면 프로필의 일정으로 본다 (3.6, 10월 6일 수정).
 * 공고는 "지금 이 기간에 이 시간으로 일을 구한다" 는 문서라 프로필보다 새 정보이기 때문이다.
 */
public class RecommendMgr {

	/* ── 추천에서 아예 빼는 기준 ──────────────────────────────────
	   일정이 안 맞으면 매칭 자체가 성사될 수 없으므로 점수를 낮게 주는 것으로는
	   부족하다. 업무·경험·평점 점수가 높으면 시간이 한 분도 안 겹치는 돌보미가
	   상위에 올라와서, 보호자가 문의 5명 중 한 자리를 헛되이 쓰게 된다.
	   그래서 아래 기준에 못 미치면 후보에서 뺀다.                              */

	/** 요청한 시각 중 이만큼은 겹쳐야 한다. 0.5 = 절반 */
	private static final double MIN_TIME_RATE = 0.5;

	/** 요청한 요일 중 이만큼은 겹쳐야 한다. 0.5 = 절반
	    월·수·금 돌봄에 월요일만 가능한 사람을 붙이면 나머지 이틀이 빈다.
	    매칭은 한 요청서에 한 명이므로 반쪽짜리가 된다.                        */
	private static final double MIN_DAY_RATE  = 0.5;

	private DBConnectionMgr pool;

	public RecommendMgr() {
		pool = DBConnectionMgr.getInstance();
	}

	/* ─────────────────────────────────────────────────────────────
	   요청서 하나에 대해 추천을 다시 계산한다.
	   요청서 등록·수정, 돌보미 프로필 수정, 승인·활동 상태 변경 시 호출한다.
	   ───────────────────────────────────────────────────────────── */
	public void makeRecommend(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;

		try {
			con = pool.getConnection();

			/* 0. 기존 추천 결과를 지운다 */
			sql = "delete from recommend where direction='TO_CAREGIVER' and request_no=?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.executeUpdate();
			pstmt.close();

			/* 1. 요청서를 읽는다 */
			sql = "select member_id, target_type, gu, day_bit, start_time, end_time, pref_gender, "
			    + "       care_type, start_date, end_date "
			    + "from care_request where request_no=?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (!rs.next()) return;

			String rOwner  = rs.getString("member_id");     /* 요청서를 쓴 사람. 돌보미일 수도 있다 */
			String rTarget = rs.getString("target_type");
			String rGu     = rs.getString("gu");
			String rDay    = rs.getString("day_bit");
			Time   rStart  = rs.getTime("start_time");
			Time   rEnd    = rs.getTime("end_time");
			String rPrefG  = rs.getString("pref_gender");   /* 선호 성별. 안 골랐으면 null */
			String rType   = rs.getString("care_type");
			Date   rSDate  = rs.getDate("start_date");
			Date   rEDate  = rs.getDate("end_date");        /* 정기인데 끝을 안 정했으면 null */
			rs.close();
			pstmt.close();

			/* 요청 기간의 마지막 날 — 공고 기간과 겹치는지 볼 때 쓴다.
			   하루 돌봄은 시작일 하루, 끝을 안 정한 정기는 끝이 없는 것으로 본다 */
			if (rSDate == null) rSDate = new Date(System.currentTimeMillis());
			Date rLast = "ONEDAY".equals(rType) ? rSDate
			           : (rEDate != null ? rEDate : Date.valueOf("9999-12-31"));

			/* 하루 돌봄은 그날 하루뿐이다. 요일은 시작일의 요일로 본다 (10월 6일 수정).
			   전에는 요일을 고르지 않으면 0000000 이 되어 요일 비율이 1.0 으로 계산됐고,
			   그날 일할 수 없는 돌보미도 일정 기준을 통과했다 */
			if ("ONEDAY".equals(rType) && rSDate != null) rDay = dayBitOf(rSDate);

			/* 요청서의 필요한 도움과 상황 태그 */
			Vector<String> rHelp = getOption(con, requestNo, "HELP");
			/* "기타" 는 보호자가 직접 적는 말이라 돌보미가 고를 수 있는 항목이 아니다.
			   비교에 넣으면 어떤 돌보미도 그 칸을 채울 수 없어 업무 점수가 모두 깎인다 (10월 7일 수정, C-21) */
			rHelp.remove("기타");
			Vector<String> rTag  = getOption(con, requestNo, "SITUATION");
			/* 추천 이유 문장에는 태그 이름을 쓴다. 코드(S01)가 그대로 화면에 나가지 않게 (10월 6일 수정) */
			Vector<String> rTagName = getTagName(con, rTag);

			/* 2. 1단계 후보 필터링
			      승인 완료 · 활동 중 · 돌봄 대상 가능 · 활동 지역 포함 · 제한 등급 제외

			      ★ 일정은 구직 공고를 먼저 본다 (3.6 "공고가 있는 돌보미는 공고의 가능 기간·일정", 10월 6일 수정)
			        게시 중(OPEN)이고 가능 기간이 요청 기간과 하루라도 겹치는 공고가 있으면
			        그 공고의 요일·시각을 쓰고, 없으면 프로필의 요일·시각을 쓴다 (coalesce).
			        기간이 안 겹치는 공고는 이번 요청과 상관없는 구직이라 프로필로 본다.
			        그렇게 하지 않으면 공고를 올린 돌보미만 기간 밖 요청에서 빠지고,
			        공고가 없는 돌보미는 그대로 남는 어긋남이 생긴다.
			        돌보미는 공고를 하나만 게시할 수 있다(CGV-06). 혹시 둘이 걸리면 최근 공고 하나만 쓴다 (아래 seen). */
			sql = "select c.member_id, "
			    + "       coalesce(j.day_bit,    c.day_bit)    as day_bit, "
			    + "       coalesce(j.start_time, c.start_time) as start_time, "
			    + "       coalesce(j.end_time,   c.end_time)   as end_time, "
			    + "       c.avg_rating, c.review_count, c.response_rate, c.gender, m.match_grade, "
			    + "       j.post_no "
			    + "from   caregiver c "
			    + "join   member m on c.member_id = m.member_id "
			    + "left join job_post j on j.member_id = c.member_id "
			    + "                    and j.status = 'OPEN' "
			    + "                    and j.start_date <= ? "
			    + "                    and j.end_date   >= ? "
			    + "where  c.approve_status = 'APPROVED' "
			    + "and    c.active_yn = 'Y' "
			    + "and    m.status = 'ACTIVE' "
			    + "and    m.match_grade != 'LIMITED' "
			    + "and    exists (select 1 from caregiver_option o "
			    + "               where o.member_id = c.member_id and o.kind='TARGET' and o.code_value = ?) "
			    + "and    exists (select 1 from caregiver_option o "
			    + "               where o.member_id = c.member_id and o.kind='REGION' and o.code_value = ?) "
			    /* 요청서를 쓴 본인은 뺀다. 돌보미도 보호자처럼 요청서를 쓸 수 있는데,
			       조건이 자기 것 그대로라 그냥 두면 자기가 100점으로 1등이 된다 */
			    + "and    c.member_id != ? "
			    + "order by 1, j.post_no desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setDate(  1, rLast);      // 공고 시작일 <= 요청 마지막 날
			pstmt.setDate(  2, rSDate);     // 공고 종료일 >= 요청 시작일
			pstmt.setString(3, rTarget);
			pstmt.setString(4, rGu);
			pstmt.setString(5, rOwner);
			rs = pstmt.executeQuery();

			Vector<RecommendBean> list = new Vector<RecommendBean>();
			Vector<String> seen = new Vector<String>();     // 이미 계산한 돌보미

			while (rs.next()) {
				String cgvId = rs.getString("member_id");
				if (seen.contains(cgvId)) continue;          // 공고가 둘 걸린 경우 — 최근 공고 줄만 쓴다
				seen.add(cgvId);
				boolean byPost = rs.getInt("post_no") > 0;   // 공고 일정으로 계산했는지 (추천 이유 문장에 쓴다)

				/* 2-1. 일정 일치 30점 = 요일 겹침 비율 × 시간 겹침 비율 */
				double dayRate  = dayOverlap(rDay, rs.getString("day_bit"));
				double timeRate = timeOverlap(rStart, rEnd, rs.getTime("start_time"), rs.getTime("end_time"));

				/* 일정이 기준에 못 미치면 추천하지 않는다.
				   예 : 야간 22~06 요청에 낮에만 일하는 09~18 돌보미
				        → 시각이 한 분도 안 겹치므로 뺀다                  */
				if (dayRate  < MIN_DAY_RATE)    continue;   // 요일이 절반도 안 맞음
				if (timeRate < MIN_TIME_RATE)   continue;   // 시각이 절반도 안 겹침

				double sched    = dayRate * timeRate;

				/* 2-2. 업무 일치 25점 = 필요한 도움 중 가능한 항목의 비율 */
				Vector<String> cTask = getCgvOption(con, cgvId, "TASK");
				double task = ratio(rHelp, cTask);

				/* 2-3. 상황 경험 15점 = 요청 상황 태그와 돌보미 경험 태그의 일치 정도 */
				Vector<String> cExp = getCgvOption(con, cgvId, "EXP");
				double expr = ratio(rTag, cExp);

				/* 2-4. 평점 15점 — 후기가 없는 신규 돌보미는 중간값(3.0) */
				double rating = (rs.getInt("review_count") > 0) ? rs.getDouble("avg_rating") : 3.0;
				double rate   = rating / 5.0;

				/* 2-5. 신뢰와 응답 15점 */
				double grade  = gradeScore(rs.getString("match_grade"));
				double resp   = rs.getInt("response_rate") / 100.0;
				double trust  = (grade + resp) / 2.0;

				/* 2-6. 선호 성별 5점 — 요청서에서 고른 성별과 맞으면 만점.
				        고르지 않았으면 아무나 괜찮다는 뜻이므로 감점하지 않는다.
				        후보에서 빼지 않고 점수만 깎는다. 말 그대로 "선호" 이기 때문이다. */
				String cGender = rs.getString("gender");
				double gender = (rPrefG == null || rPrefG.trim().equals("")
				                 || rPrefG.equals(cGender)) ? 1.0 : 0.0;

				int score = (int) Math.round(sched * 28 + task * 24 + expr * 14
				                           + rate * 14 + trust * 15 + gender * 5);

				RecommendBean bean = new RecommendBean();
				bean.setCaregiverId(cgvId);
				bean.setScore(score);
				bean.setReason(makeReason(byPost, sched, task, rHelp.size() > 0, rTag, rTagName, cExp, rs.getInt("review_count"), rating));
				list.add(bean);
			}
			rs.close();
			pstmt.close();

			/* 3. 점수 순으로 정렬하여 상위 10명만 저장한다 */
			list.sort((a, b) -> b.getScore() - a.getScore());

			sql = "insert into recommend (direction, request_no, caregiver_id, score, reason) "
			    + "values ('TO_CAREGIVER', ?, ?, ?, ?)";
			pstmt = con.prepareStatement(sql);
			for (int i = 0; i < list.size() && i < 10; i++) {
				pstmt.setInt(1, requestNo);
				pstmt.setString(2, list.get(i).getCaregiverId());
				pstmt.setInt(3, list.get(i).getScore());
				pstmt.setString(4, list.get(i).getReason());
				pstmt.executeUpdate();
			}

		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
	}

	/* ─────────────────────────────────────────────────────────────
	   요청서의 추천 결과를 지운다.
	   요청서가 취소·종료되거나 매칭이 확정되면 부른다 (기능 설계서 3.6).
	   ───────────────────────────────────────────────────────────── */
	public void deleteRecommend(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		String sql = null;

		try {
			con = pool.getConnection();
			sql = "delete from recommend where direction = 'TO_CAREGIVER' and request_no = ?";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			pstmt.executeUpdate();
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt);
		}
	}

	/* ─────────────────────────────────────────────────────────────
	   요일 겹침 비율 — day_bit 는 월화수목금토일 순서의 7자리 문자열
	   ───────────────────────────────────────────────────────────── */
	/* 날짜 하루의 요일을 7자리 비트로 — 월요일이 맨 앞이다 (10월 6일 추가)
	   예 : 2026-10-26(월) → 1000000 */
	private String dayBitOf(Date d) {
		int idx = d.toLocalDate().getDayOfWeek().getValue() - 1;     // 월=0 … 일=6
		StringBuffer sb = new StringBuffer("0000000");
		sb.setCharAt(idx, '1');
		return sb.toString();
	}

	/* 요일 겹침 비율 — 요청 요일 중 돌보미가 되는 요일의 비율.
	   요청 요일이 하나도 없으면(예전에 저장된 정기·기타 요청서) 요일 조건이 없는 것으로 보고 1.0.
	   하루 돌봄은 위에서 시작일의 요일로 바꿔 두므로 여기에 0000000 으로 오지 않는다.
	   일곱 자리가 아니면 계산할 수 없으므로 0 (전에는 여기서 오류가 나 추천이 통째로 비었다) */
	private double dayOverlap(String rDay, String cDay) {
		if (rDay == null || cDay == null || rDay.length() < 7 || cDay.length() < 7) return 0;
		int need = 0, both = 0;
		for (int i = 0; i < 7; i++) {
			if (rDay.charAt(i) == '1') {
				need++;
				if (cDay.charAt(i) == '1') both++;
			}
		}
		return (need == 0) ? 1.0 : (double) both / need;
	}

	/* ─────────────────────────────────────────────────────────────
	   시간 겹침 비율 — 분으로 바꿔 계산한다.
	   종료가 시작보다 이르면 자정을 넘은 것이므로 1,440분을 더한다(야간 돌봄).
	   돌보미 구간을 하루 앞뒤로 밀어 세 번 비교해야 22:00~06:00 같은 경우가 맞는다.
	   ───────────────────────────────────────────────────────────── */
	private double timeOverlap(Time rs, Time re, Time cs, Time ce) {
		if (rs == null || re == null || cs == null || ce == null) return 0;

		int r1 = toMin(rs), r2 = toMin(re);
		int c1 = toMin(cs), c2 = toMin(ce);
		if (r2 <= r1) r2 += 1440;
		if (c2 <= c1) c2 += 1440;

		int both = overlap(r1, r2, c1, c2)
		         + overlap(r1, r2, c1 + 1440, c2 + 1440)
		         + overlap(r1, r2, c1 - 1440, c2 - 1440);

		int need = r2 - r1;
		return (need <= 0) ? 0 : Math.min(1.0, (double) both / need);
	}

	private int overlap(int a1, int a2, int b1, int b2) {
		int v = Math.min(a2, b2) - Math.max(a1, b1);
		return (v > 0) ? v : 0;
	}

	/** TIME 을 분으로 바꾼다. Time.getHours() 는 deprecated 라 문자열에서 읽는다 */
	private int toMin(Time t) {
		String s = t.toString();                       // "09:00:00"
		int h = Integer.parseInt(s.substring(0, 2));
		int m = Integer.parseInt(s.substring(3, 5));
		return h * 60 + m;
	}

	/* 요청 항목 중 돌보미가 가진 항목의 비율 */
	private double ratio(Vector<String> need, Vector<String> have) {
		if (need == null || need.size() == 0) return 1.0;
		int cnt = 0;
		for (int i = 0; i < need.size(); i++) {
			if (have.contains(need.get(i))) cnt++;
		}
		return (double) cnt / need.size();
	}

	private double gradeScore(String grade) {
		if ("EXCELLENT".equals(grade)) return 1.0;
		if ("NORMAL".equals(grade))    return 0.7;
		if ("CAUTION".equals(grade))   return 0.3;
		return 0.0;
	}

	/* 추천 이유 문장 — 점수 기여가 큰 항목만 적는다 */
	private String makeReason(boolean byPost, double sched, double task, boolean hasHelp,
	                          Vector<String> rTag, Vector<String> rTagName, Vector<String> cExp,
	                          int reviewCount, double rating) {
		StringBuffer sb = new StringBuffer();
		/* 공고 일정으로 계산했으면 그렇게 적는다. 보호자가 공고를 열어 보면 같은 일정이 나온다 (10월 6일 추가) */
		if (sched >= 0.99) sb.append(byPost ? "구직 공고 일정과 모두 일치" : "요청 일정과 모두 일치");
		else if (sched >= 0.6) sb.append(byPost ? "구직 공고 일정 대부분 가능" : "일정 대부분 가능");

		/* 고른 도움이 "기타" 뿐이면 비교할 것이 없으므로 "모두 가능" 이라고 적지 않는다 */
		if (task >= 0.99 && hasHelp) {
			if (sb.length() > 0) sb.append(" · ");
			sb.append("필요한 도움 모두 가능");
		}
		for (int i = 0; i < rTag.size(); i++) {
			if (cExp.contains(rTag.get(i))) {
				if (sb.length() > 0) sb.append(" · ");
				sb.append(rTagName.get(i)).append(" 돌봄 경험 있음");
				break;
			}
		}
		if (reviewCount > 0) {
			if (sb.length() > 0) sb.append(" · ");
			sb.append("평점 ").append(rating);
		}
		return sb.toString();
	}

	/* 태그 코드를 이름으로 바꾼다 (10월 6일 추가).
	   rTag 와 같은 순서로 돌려준다. 이름을 못 찾으면(없는 태그) 코드를 그대로 둔다. */
	private Vector<String> getTagName(Connection con, Vector<String> codes) throws Exception {
		Vector<String> v = new Vector<String>();
		String sql = "select tag_name from tag where tag_code=?";
		PreparedStatement p = con.prepareStatement(sql);
		for (int i = 0; i < codes.size(); i++) {
			p.setString(1, codes.get(i));
			ResultSet r = p.executeQuery();
			v.add(r.next() ? r.getString(1) : codes.get(i));
			r.close();
		}
		p.close();
		return v;
	}

	/* 요청서 선택 항목 */
	private Vector<String> getOption(Connection con, int requestNo, String kind) throws Exception {
		Vector<String> v = new Vector<String>();
		String sql = "select code_value, tag_code from request_option where request_no=? and kind=?";
		PreparedStatement p = con.prepareStatement(sql);
		p.setInt(1, requestNo);
		p.setString(2, kind);
		ResultSet r = p.executeQuery();
		while (r.next()) {
			String val = "SITUATION".equals(kind) ? r.getString("tag_code") : r.getString("code_value");
			if (val != null) v.add(val);
		}
		r.close();
		p.close();
		return v;
	}

	/* 돌보미 선택 항목 */
	private Vector<String> getCgvOption(Connection con, String memberId, String kind) throws Exception {
		Vector<String> v = new Vector<String>();
		String sql = "select code_value, tag_code from caregiver_option where member_id=? and kind=?";
		PreparedStatement p = con.prepareStatement(sql);
		p.setString(1, memberId);
		p.setString(2, kind);
		ResultSet r = p.executeQuery();
		while (r.next()) {
			String val = "EXP".equals(kind) ? r.getString("tag_code") : r.getString("code_value");
			if (val != null) v.add(val);
		}
		r.close();
		p.close();
		return v;
	}

	/* ─────────────────────────────────────────────────────────────
	   추천 목록 조회 — 화면 5 용 (MAT-05)

	   getRecommend() 는 recommend 테이블만 읽으므로 점수와 이유밖에 없다.
	   화면에는 이름·지역·경력·평점·금액도 나와야 하므로 여기서는
	   member 와 caregiver 를 함께 읽는다.

	   sort 는 화면 위쪽 탭에서 온다.
	     score(기본) 점수 순 / star 평점 순 / pay 금액 낮은 순
	   받은 값을 그대로 SQL 에 붙이면 안 되므로(SQL 삽입)
	   아는 값일 때만 미리 정해 둔 문장으로 바꾼다.
	   ───────────────────────────────────────────────────────────── */
	public Vector<RecommendBean> listRecommend(int requestNo, String sort) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		String order = null;
		Vector<RecommendBean> vlist = new Vector<RecommendBean>();

		/* 정해 둔 세 가지 말고는 전부 점수 순으로 본다 */
		if ("star".equals(sort))     order = " order by c.avg_rating desc, r.score desc";
		/* 금액 낮은 순 — 금액을 안 적은(협의) 돌보미는 0원이라 맨 앞에 오므로 뒤로 보낸다 (10월 6일 수정) */
		else if ("pay".equals(sort)) order = " order by (c.pay is null or c.pay = 0), c.pay asc, r.score desc";
		else                         order = " order by r.score desc";

		try {
			con = pool.getConnection();
			sql = "select r.rec_no, r.caregiver_id, r.score, r.reason,"
			    + "       m.name, m.gu, m.match_grade,"
			    /* 사진 — 본인이 올린 것이 있으면 그것, 없으면 시연용.
			       고르는 규칙은 아래 photoSrc() 한 곳에만 둔다. 화면마다 따로 읽지 않는다. */
			    + "       (select u.saved_name from upload_file u"
			    + "         where u.use_kind = 'PROFILE' and u.member_id = m.member_id"
			    + "         order by u.file_no desc limit 1) as up_img, m.profile_img,"
			    + "       c.gender, c.age_range, c.career_year,"
			    + "       c.avg_rating, c.review_count, c.pay, c.pay_nego, c.response_rate"
			    + "  from recommend r, member m, caregiver c"
			    + " where r.caregiver_id = m.member_id"
			    + "   and r.caregiver_id = c.member_id"
			    + "   and r.direction = 'TO_CAREGIVER'"
			    + "   and r.request_no = ?"
			    /* 저장된 추천이라도 지금 정지·탈퇴했거나 쉬는 중·제한 등급인 돌보미는 보이지 않는다 (10월 6일 추가).
			       추천은 저장해 두고 읽기 때문에, 그 뒤에 상태가 바뀐 돌보미가 남아 있을 수 있다 */
			    + "   and m.status = 'ACTIVE'"
			    + "   and c.approve_status = 'APPROVED'"
			    + "   and c.active_yn = 'Y'"
			    + "   and m.match_grade != 'LIMITED'"
			    + order;
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				RecommendBean bean = new RecommendBean();
				bean.setRecNo(rs.getInt("rec_no"));
				bean.setCaregiverId(rs.getString("caregiver_id"));
				bean.setScore(rs.getInt("score"));
				bean.setReason(rs.getString("reason"));
				bean.setPhotoSrc(photoSrc(rs.getString("up_img"), rs.getString("profile_img")));
				/* 매칭이 확정되기 전에는 실명을 보여 주지 않는다.
				   화면에서 실수로 내보내는 일이 없도록 여기서 미리 가린다. */
				bean.setMaskName(maskName(rs.getString("name")));
				bean.setGu(rs.getString("gu"));
				bean.setMatchGrade(rs.getString("match_grade"));
				bean.setGender(rs.getString("gender"));
				bean.setAgeRange(rs.getString("age_range"));
				bean.setCareerYear(rs.getInt("career_year"));
				bean.setAvgRating(rs.getDouble("avg_rating"));
				bean.setReviewCount(rs.getInt("review_count"));
				bean.setPay(rs.getInt("pay"));
				bean.setPayNego(rs.getString("pay_nego"));
				bean.setResponseRate(rs.getInt("response_rate"));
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
	 * 이 요청서로 지금 문의 중인 돌보미 수. 한 요청서에 다섯 명까지 걸 수 있다.
	 * 끝난 대화(CLOSED · REJECTED)는 세지 않는다.
	 */
	/**
	 * 그 요청서에 저장된 추천 수.
	 * 목록에서 "12명 추천" 처럼 숫자만 필요할 때 쓴다. listRecommend 를 불러
	 * 크기를 세면 Bean 을 열 개 만드는 셈이라 낭비다.
	 */
	public int countRecommend(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			/* listRecommend 와 같은 조건으로 센다. 숫자와 목록이 어긋나지 않게 (10월 6일 수정) */
			sql = "select count(*) from recommend r, member m, caregiver c"
			    + " where r.caregiver_id = m.member_id"
			    + "   and r.caregiver_id = c.member_id"
			    + "   and r.direction = 'TO_CAREGIVER'"
			    + "   and r.request_no = ?"
			    + "   and m.status = 'ACTIVE'"
			    + "   and c.approve_status = 'APPROVED'"
			    + "   and c.active_yn = 'Y'"
			    + "   and m.match_grade != 'LIMITED'";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			if (rs.next()) count = rs.getInt(1);
		} catch (Exception e2) {
			e2.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return count;
	}

	public int countLink(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		int count = 0;

		try {
			con = pool.getConnection();
			sql = "select count(*) from care_link"
			    + " where request_no = ?"
			    + "   and status in ('CHAT', 'OFFERED', 'ACCEPTED')";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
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
	   맞춤 돌보미 추천 — 화면 4 용 (MAT-15)

	   요청서가 아직 없는 보호자에게도 돌봄 프로필(마이페이지에서 정한 돌봄 대상과
	   활동 지역)에 맞는, 지금 구직 공고를 올려 둔 돌보미를 보여 준다.
	   요청서 추천(makeRecommend)처럼 점수를 저장하지 않고 그때그때 읽는다.
	   일정 조건이 없으니 점수를 매길 근거가 없기 때문이다.

	   거르는 조건은 makeRecommend 의 1단계와 같다.
	     승인 완료 · 활동 중 · 정상 회원 · 제한 등급 제외 · 활동 지역 포함 · 돌봄 대상 가능
	   돌봄 대상을 아직 정하지 않은 회원이면 대상 조건은 빼고 지역만 본다.
	   memberId 를 null 로 주면 지역·대상 조건 없이 고른다 (메인 화면의 "추천 돌보미").
	   정렬 : 우수 등급 먼저, 그다음 평점, 응답률
	   ───────────────────────────────────────────────────────────── */
	public Vector<RecommendBean> listForProfile(String memberId, int limit) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<RecommendBean> vlist = new Vector<RecommendBean>();

		try {
			con = pool.getConnection();
			sql = "select c.member_id, m.name, m.gu, m.match_grade,"
			    + "       c.gender, c.age_range, c.career_year, c.avg_rating, c.review_count,"
			    + "       c.pay, c.pay_nego, c.response_rate,"
			    /* ★ 사진 두 칸은 반드시 맨 뒤에 붙인다.
			          아래 order by 가 컬럼 번호(13·8·12)를 쓰므로 중간에 끼우면 정렬이 조용히 바뀐다 */
			    + "       (m.match_grade = 'EXCELLENT') as excellent, m.profile_img,"
			    + "       (select u.saved_name from upload_file u"
			    + "         where u.use_kind = 'PROFILE' and u.member_id = m.member_id"
			    + "         order by u.file_no desc limit 1) as up_img"
			    + "  from caregiver c join member m on c.member_id = m.member_id"
			    + " where c.approve_status = 'APPROVED'"
			    + "   and c.active_yn = 'Y'"
			    + "   and m.status = 'ACTIVE'"
			    + "   and m.match_grade != 'LIMITED'"
			    /* 지금 구직 중 — 기간이 남은 공고가 있다 */
			    + "   and exists (select 1 from job_post p"
			    + "                where p.member_id = c.member_id"
			    + "                  and p.status = 'OPEN' and p.end_date >= curdate())";

			/* memberId 가 null 이면(비회원 · 메인 화면) 지역과 대상 조건 없이 고른다 */
			if (memberId != null) {
				/* 본인은 뺀다. 돌보미가 보호자로 쓸 때 자기가 후보에 들어온다 */
				sql += "   and c.member_id != ?";
				/* 활동 지역에 보호자의 구가 들어 있다 */
				sql += "   and exists (select 1 from caregiver_option o, member u"
				    +  "                where u.member_id = ?"
				    +  "                  and o.member_id = c.member_id"
				    +  "                  and o.kind = 'REGION' and o.code_value = u.gu)"
				/* 돌봄 대상 — 정하지 않았으면 이 조건은 통과 */
				    +  "   and (not exists (select 1 from member_option t"
				    +  "                     where t.member_id = ? and t.kind = 'TARGET')"
				    +  "        or exists (select 1 from caregiver_option o"
				    +  "                    where o.member_id = c.member_id and o.kind = 'TARGET'"
				    +  "                      and o.code_value in (select t.code_value from member_option t"
				    +  "                                            where t.member_id = ? and t.kind = 'TARGET')))";
			}
			sql += " order by 13 desc, 8 desc, 12 desc"
			    +  " limit ?";
			pstmt = con.prepareStatement(sql);
			int k = 1;
			if (memberId != null) {
				pstmt.setString(k++, memberId);   /* 본인 제외 */
				pstmt.setString(k++, memberId);
				pstmt.setString(k++, memberId);
				pstmt.setString(k++, memberId);
			}
			pstmt.setInt(k, limit);
			rs = pstmt.executeQuery();

			while (rs.next()) {
				RecommendBean bean = new RecommendBean();
				bean.setCaregiverId(rs.getString("member_id"));
				bean.setMaskName(maskName(rs.getString("name")));
				bean.setPhotoSrc(photoSrc(rs.getString("up_img"), rs.getString("profile_img")));
				bean.setGu(rs.getString("gu"));
				bean.setMatchGrade(rs.getString("match_grade"));
				bean.setGender(rs.getString("gender"));
				bean.setAgeRange(rs.getString("age_range"));
				bean.setCareerYear(rs.getInt("career_year"));
				bean.setAvgRating(rs.getDouble("avg_rating"));
				bean.setReviewCount(rs.getInt("review_count"));
				bean.setPay(rs.getInt("pay"));
				bean.setPayNego(rs.getString("pay_nego"));
				bean.setResponseRate(rs.getInt("response_rate"));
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
	 * 이름 가운데를 가린다. 김철수 → 김○○ / 남궁민수 → 남○○○ / 이하 → 이○
	 */
	/**
	 * 프로필 사진 주소를 만든다. 앞의 contextPath 는 화면에서 붙인다.
	 * 본인이 올린 사진이 있으면 그것(/file 서블릿), 없으면 시연용(webapp/img/profile),
	 * 둘 다 없으면 null 이다. null 이면 화면에서 이니셜이나 아이콘을 보여 준다.
	 *
	 * 파일이 두 폴더에 나뉜 것은 배포 방식이 달라서다. 시연용 사진은 git 으로 따라가야
	 * 팀원 모두가 같은 화면을 보고, 올린 사진은 톰캣 바깥에 쌓이므로 서블릿으로 꺼낸다.
	 * 데이터는 upload_file 하나다. 고르는 규칙은 여기와 CaregiverMgr.getPhotoSrc 뿐이다.
	 */
	private String photoSrc(String upName, String seedName) {
		try {
			if (upName != null && upName.length() > 0)
				return "/file?kind=PROFILE&name=" + java.net.URLEncoder.encode(upName, "UTF-8");
		} catch (Exception e2) {
			e2.printStackTrace();
		}
		if (seedName != null && seedName.length() > 0) return "/img/profile/" + seedName;
		return null;
	}

	private String maskName(String name) {
		if (name == null || name.length() == 0) return "";
		StringBuffer sb = new StringBuffer();
		sb.append(name.charAt(0));
		for (int i = 1; i < name.length(); i++) sb.append("○");
		return sb.toString();
	}

	/* ─────────────────────────────────────────────────────────────
	   추천 결과 조회 (MAT-05)
	   ───────────────────────────────────────────────────────────── */
	public Vector<RecommendBean> getRecommend(int requestNo) {
		Connection con = null;
		PreparedStatement pstmt = null;
		ResultSet rs = null;
		String sql = null;
		Vector<RecommendBean> list = new Vector<RecommendBean>();

		try {
			con = pool.getConnection();
			sql = "select rec_no, caregiver_id, score, reason from recommend "
			    + "where direction='TO_CAREGIVER' and request_no=? order by 3 desc";
			pstmt = con.prepareStatement(sql);
			pstmt.setInt(1, requestNo);
			rs = pstmt.executeQuery();
			while (rs.next()) {
				RecommendBean bean = new RecommendBean();
				bean.setRecNo(rs.getInt("rec_no"));
				bean.setCaregiverId(rs.getString("caregiver_id"));
				bean.setScore(rs.getInt("score"));
				bean.setReason(rs.getString("reason"));
				list.add(bean);
			}
		} catch (Exception e) {
			e.printStackTrace();
		} finally {
			pool.freeConnection(con, pstmt, rs);
		}
		return list;
	}
}
