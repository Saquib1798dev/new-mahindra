class AddProposalRequestHeaderIdToRequests < ActiveRecord::Migration
  def change
    add_column "requests", "proposal_request_header_id", :integer
  end
end
