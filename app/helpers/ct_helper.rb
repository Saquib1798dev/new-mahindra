module CtHelper
  def hours_and_mins(mins)
    "#{mins/60}:#{'%02d' % (mins%60)}"
  end

  def mins_in_persons(mins, shift_duration_in_mins)
    "#{'%.1f' % (mins.to_f / shift_duration_in_mins)} persons"
  end

  def fraction_to_percentage(frac)
    frac.present? ? "#{'%.2f' % (frac * 100)}%" : '-'
  end
end
