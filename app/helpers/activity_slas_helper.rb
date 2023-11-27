module ActivitySlasHelper
  def get_activity1_days_and_time(activity)
    (activity.next_activity1_target_days == 0 ? 'same day' : ('+' + activity.next_activity1_target_days.to_s + ' days')) + ', ' +activity.next_activity1_target_time
  end

  def get_activity2_days_and_time(activity)
    (activity.next_activity2_target_days == 0 ? 'same day' : ('+' + activity.next_activity2_target_days.to_s + ' days')) + ', ' +activity.next_activity2_target_time
  end

  def get_activity3_days_and_time(activity)
    (activity.next_activity3_target_days == 0 ? 'same day' : ('+' + activity.next_activity3_target_days.to_s + ' days')) + ', ' +activity.next_activity3_target_time
  end
end
