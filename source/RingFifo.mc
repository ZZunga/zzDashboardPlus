import Toybox.Lang;

module DataFieldUtils {
(:filter)
	class RingFifo {

		hidden var _buf as Array or Null;
		hidden var _len as Number or Null;
		hidden var _i as Number or Null;

		// 변수 정의, len(3) 수 만큼 배열 선언
		function initialize(len, val) {
			_buf = new[len];
			_len = len;
			_i = 0;
			reset(val);
		}

		// 배열 초기화
		function reset(val as Float) as Void {
			for (var i = 0; i < _len; i++) {
				_buf[i] = val;
			}
		}

		// _i=0, len=3, _buf[0]=val
		// => _i=1, _buf[1]=val 
		// => _i=2, _buf[2]=val
		// => _i=0
		// _buf 배열에 i 값을 순차적으로 할당  
		hidden function wrap_index(i as Number) as Number {
			while (i < 0) {
				i += _len;
			}
			while (i >= _len) {
				i -= _len;
			}
			return i;
		}
		function push_pop(val as Float) as Array {
			var pop = _buf[_i];
			_buf[_i] = val;
			_i = wrap_index(_i + 1);
			return pop;
		}

		function at(i as Number) as Array{
			return _buf[wrap_index(i + _i)];
		}
	}
}