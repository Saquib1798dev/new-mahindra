class EtaComputationJob < ActiveRecord::Base
  belongs_to :event
  belongs_to :eta_computable_obj, polymorphic: true

  STATUS_INITIAL     = "initial"
  STATUS_SKIPPED     = "skipped"
  STATUS_COMPLETED   = "completed"

  VALID_STATUS       = [STATUS_INITIAL, STATUS_SKIPPED, STATUS_COMPLETED]

  validates    :status, inclusion: { in: VALID_STATUS }
  validates    :eta_computable_obj_id, presence: true
  validates    :eta_computable_obj_type, presence: true

#   after_create :trigger_eta_computation_offline

  def trigger_eta_computation_offline
    return unless is_valid_request?
    if SidekiqWorker.is_worker_active?(EtaComputationJobTriggerEtaComputationWorker)
      Rails.logger.info("EtaComputationJob---trigger_eta_computation_offline---EtaComputationJobTriggerEtaComputationWorker---")
      EtaComputationJobTriggerEtaComputationWorker.set(queue: 'compute_eta').perform_async(self.id)
    else
      Rails.logger.info("EtaComputationJob---trigger_eta_computation_offline---DelayedJob---")
      send_later_with_options({queue: 'compute_eta'}, :trigger_eta_computation)
    end

    send_later_with_options({queue: 'compute_eta'}, :trigger_eta_computation)
  end

  def trigger_eta_computation
    EtaComputationJob.transaction do
      _coordinate = Coordinate.new(lat: lat.to_f, lng: lng.to_f)
      eta_computable_obj.recompute_eta_from_intransit(_coordinate, event_time)
      self.update_attributes!(status: STATUS_COMPLETED)
    end
  end

  private

  def is_valid_request?
    return false unless lat.present? && lng.present?
    return false if eta_computable_obj.closed?

    reached_destination  = eta_computable_obj.respond_to?(:reached_destination_facility?) && eta_computable_obj.reached_destination_facility?

    last_eta_modified_on         = eta_computable_obj.events.where(event_type: Event::ETA_MODIFIED).sort_by(&:occurred_at).last.try(:occurred_at)
    eta_revised_after_event_time = last_eta_modified_on.present? ? Time.zone.parse(last_eta_modified_on.to_s) > Time.zone.parse(event_time.to_s) : false

    !reached_destination && !eta_revised_after_event_time
  end

end

# == Schema Information
#
# Table name: eta_computation_jobs
#
#  id                      :integer          not null, primary key
#  event_id                :integer
#  status                  :string(255)
#  eta_computable_obj_id   :integer
#  eta_computable_obj_type :string(255)
#  event_time              :datetime
#  lat                     :decimal(10, 8)
#  lng                     :decimal(10, 8)
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#
