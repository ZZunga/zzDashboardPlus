import Toybox.Lang;

module DataFieldUtils {
(:filter)
	class AvgFilter {

		// N개 이동평균 필터링
		hidden var _N;		// N
		hidden var _fifo;	// val N배열
		hidden var _gain;	// 1 / N * 100
		hidden var _y;		// N * val
		
		function initialize(len as Number, val as Float, gain as Float) {
			_N = len;
			_gain = gain;
			// 평균 개수가 1이면 필터링 중단
			if (_N == 1) {
				return;
			}
			_fifo = new RingFifo(_N, val);
  			// _N 개수만큼 데이터를 필터링
  			_y = _N * val;
		}

		function reset(val as Float) as Void{
			if (_N == 1) {
				return;
			}
			_fifo.reset(val);
  			// initialize the accumulator
  			_y = _N * val;
		}

		// 경사도 데이터를 입력받아서 필터링1이면 그값 그대로 리턴
		// 필터링 > 1 이면 합산 누적하여 gain(1/n) 을 곱하여 리턴
		function push_back(x as Float) as Float{
			if (_N == 1)  {
				return x * _gain;
			}
    		_y += x - _fifo.push_pop(x);
    		return _y * _gain;
		}

	}
}