#!/usr/bin/env bash
# 정합 검사를 검사한다. **8/8 초록인 것과 8건이 무언가를 지키는 것은 다르다.**
set -uo pipefail
F=index.html; BAK=$(mktemp); cp $F $BAK
trap 'cp $BAK $F; rm -f $BAK' EXIT
pass=0; fail=0

case_() {  # <이름> <sed 표현식>
  cp "$BAK" "$F"
  if ! perl -0pi -e "$2" "$F" 2>/dev/null; then
    printf '  🔴 도구 %s — 변조 실패. 결과를 믿지 마라\n' "$1"; fail=$((fail+1)); return
  fi
  if cmp -s "$BAK" "$F"; then
    printf '  🔴 도구 %s — 파일이 안 바뀌었다. 결과를 믿지 마라\n' "$1"; fail=$((fail+1)); return
  fi
  if ./verify_contact.sh >/dev/null 2>&1; then
    printf '  🔴 %s — **미검출**\n' "$1"; fail=$((fail+1))
  else
    printf '  ✅ %s — 잡았다\n' "$1"; pass=$((pass+1))
  fi
  cp "$BAK" "$F"
}

echo "═══ 개인정보처리방침 변조 ═══"
case_ 'S1 이메일을 한 곳만 고친다 (영문 요약을 빠뜨린다)' \
  's/professian-support\@naver\.com/sh11ddong\@gmail.com/'
case_ 'S2 🔴 링크와 표시를 갈라놓는다' \
  's{mailto:professian-support\@naver\.com">professian-support\@naver\.com}{mailto:sh11ddong\@gmail.com">professian-support\@naver.com}'
case_ 'S3 상호를 지운다' 's/해드리오//g'
case_ 'S4 보호책임자 항목을 지운다' 's/개인정보 보호책임자//g'
case_ 'S5 🔴 Firebase 처리위탁을 지운다 (스토어 신고와 갈린다)' 's/Google LLC//g'
case_ 'S6 🔴 「개인정보를 수집하지 않습니다」를 되살린다' \
  's{<h2>1\. 개요</h2>}{<p>써도돼는 이용자의 개인정보를 수집하지 않습니다.</p><h2>1. 개요</h2>}'
case_ 'S7 최종 수정일을 안 올린다' 's/최종 수정일: 2026년 12월 9일/최종 수정일: 2026년 8월 8일/'

case_ 'S8 🔴 말로 입력의 마이크 고지를 지운다' 's/마이크\(녹음\) 권한을 요청하지 않습니다//g'
case_ 'S9 위젯 고지(4-2)를 지운다' 's/홈 화면 위젯/가정용 단말/g'
case_ 'S10 🔴 알림에 금액·이름을 싣지 않는다는 말을 지운다' 's/알림에는 <strong>금액과 항목 이름을 싣지 않습니다.<\/strong>//g'
case_ 'S11 결산 카드 고지(4-4)를 지운다' 's/결산 카드/공유 그림/g'

# 하네스 자기변조 — 없는 문자열
cp "$BAK" "$F"
perl -0pi -e 's/THIS_STRING_DOES_NOT_EXIST//' "$F"
if cmp -s "$BAK" "$F"; then
  printf '  🟠 하네스 H (일부러) 없는 문자열 — 파일이 안 바뀌었다. 정답이다\n'; pass=$((pass+1))
else
  printf '  🔴 도구 H 없는 문자열인데 파일이 바뀌었다\n'; fail=$((fail+1))
fi
cp "$BAK" "$F"

echo
echo "═══ $pass/$((pass+fail)) ═══"
[[ $fail -eq 0 ]]
