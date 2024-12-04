class BatchHeader < ActiveRecord::Base
  include StateMethods
  include Xmlable

  CREATED     = 'created'
  IN_PROGRESS = 'in_progress' 
  UPLOADED    = 'uploaded'
  STATUS_SEQUENCE_ARRAY = [CREATED, IN_PROGRESS, UPLOADED]
  belongs_to  :provision_header
  after_save  :set_provision_header_status, if: Proc.new { |l| l.status_previously_changed? }
  define_state_methods STATUS_SEQUENCE_ARRAY, :status
  has_many   :events, :as => :eventable, :dependent => :destroy

  def post_data
    #It may be move to cost and revenue batch header
  end

  def all_events
    events.order(:occurred_at)
  end

  protected

  def set_provision_header_status
    provision_header.update_attributes(status: ProvisionHeader::SUBMITTED) if provision_header.batch_headers.all?(&:uploaded?)
  end
end

# == Schema Information
#
# Table name: batch_headers
#
#  id                  :integer          not null, primary key
#  type                :string(60)
#  batch_id            :string(60)
#  provision_header_id :integer
#  status              :string(60)
#  submitted_at        :datetime
#  completed_at        :datetime
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  doc_number          :string(60)
#  ref1                :string(255)
#  ref2                :string(255)
#  ref3                :string(255)
#
# Indexes
#
#  index_batch_headers_on_batch_id                      (batch_id)
#  index_batch_headers_on_type_and_provision_header_id  (type,provision_header_id)
#
