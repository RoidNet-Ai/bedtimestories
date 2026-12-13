/// The clock a listener hears, as opposed to the clock the player keeps.
///
/// A story read in more than one clip is a playlist, and the player reports the
/// position and the duration of the clip that is playing right now. That is the
/// wrong pair to put under the scrubber: a parent watching s40 saw the bar jump
/// backwards at the join and the total change from 2:04 to 2:37 halfway through
/// a story they had been told was five minutes.
///
/// So the reader reports story time: position measured from the start of the
/// first clip, duration summed over all of them. This class is that arithmetic,
/// kept out of the player so it can be tested without an audio device.
class StoryTimeline {
  StoryTimeline(List<Duration> parts) : _parts = List<Duration>.unmodifiable(parts);

  final List<Duration> _parts;

  /// No known parts: one clip of unknown length, so the player's own numbers
  /// are the best available and [isEmpty] tells the caller to use them.
  bool get isEmpty => _parts.isEmpty;

  int get length => _parts.length;

  Duration get total => _parts.fold(Duration.zero, (sum, p) => sum + p);

  /// Where the part at [index] starts, measured from the start of the story.
  Duration offsetOf(int index) {
    var sum = Duration.zero;
    for (var i = 0; i < index && i < _parts.length; i++) {
      sum += _parts[i];
    }
    return sum;
  }

  /// Story time for a position inside the part at [index].
  Duration at(int index, Duration within) => offsetOf(index) + within;

  /// The part a story position falls in, and how far into it. A position past
  /// the end lands at the end of the last part, and a negative one at the
  /// start of the first, because a scrubber can be dragged to either rail.
  ({int index, Duration within}) locate(Duration position) {
    if (position <= Duration.zero) return (index: 0, within: Duration.zero);
    if (_parts.isEmpty) return (index: 0, within: position);
    var remaining = position;
    for (var i = 0; i < _parts.length; i++) {
      if (remaining < _parts[i]) return (index: i, within: remaining);
      remaining -= _parts[i];
    }
    final last = _parts.length - 1;
    return (index: last, within: _parts[last]);
  }
}
