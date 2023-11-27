class DataMigrateRfpsToRfpHeaders < ActiveRecord::Migration
  def up
    ProposalRequest.all.
      select { |rfp| rfp.proposal_request_header_id.blank? }.
      each_with_index { |rfp|
      rfp_header =
        ProposalRequestHeader.create(starts_at: rfp.rfp_start_date,
                                     ends_at: rfp.rfp_end_date,
                                     due_at: rfp.rfp_due_date,
                                     reference: "RFP_#{rfp.id}",
                                     requester_id: rfp.requester_id)
       rfp.update_attribute(:proposal_request_header_id, rfp_header.id)
      }
  end

  def down
  end
end
