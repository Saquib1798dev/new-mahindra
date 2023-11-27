class DriverTrackingStatus < ActiveRecord::Base
  belongs_to :driver
  belongs_to :challan

  CREATED = 'Created'
  TRACKING_STARTED = 'Tracking Started' 
  CLOSED = 'Closed'
  CANCELED = 'Canceled'

  def close!(time=Time.current)
    self.update_attributes!(tracking_status: CLOSED, closed_time: time)
  end

  def start_tracking!
    self.update_attributes!(tracking_status: TRACKING_STARTED)
  end

  def closed?
    self.tracking_status == CLOSED
  end

  def tracking_started?
    self.tracking_status == TRACKING_STARTED
  end
end

# == Schema Information
#
# Table name: driver_tracking_statuses
#
#  id              :integer          not null, primary key
#  driver_id       :integer
#  challan_id      :integer
#  driver_number   :string(255)
#  tracking_status :string(255)
#  closed_time     :datetime
#  created_at      :datetime
#  updated_at      :datetime
#
