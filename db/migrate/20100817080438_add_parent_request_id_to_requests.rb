class AddParentRequestIdToRequests < ActiveRecord::Migration
  def self.up
    add_column :requests, :parent_request_id, :integer
    add_column :requests, :is_consolidated_request, :boolean, :default => false

    add_column :consignment_contents, :original_request_id, :integer
    add_column :lr_contents, :request_id, :integer

    add_index  :requests, :parent_request_id

    ConsignmentContent.transaction do
      Quote.all.each do |q|
        q.consignment_contents.update_all(:original_request_id => q.id)
      end
    end

    LrContent.transaction do
      Lr.all.each do |lr|
        lr.lr_contents.update_all(:request_id => lr.request_id) if lr.request_id.present?
      end
    end
  end

  def self.down
    remove_column :requests, :parent_request_id
    remove_column :requests, :is_consolidated_request
    remove_column :consignment_contents, :original_request_id
    remove_column :lr_contents, :request_id
    remove_index  :requests, :parent_request_id
  end
end
