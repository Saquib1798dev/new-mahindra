class AddInboundAndOutboundConsignmentTypes < ActiveRecord::Migration
  def up
    CategoryCode.create(name: "INBOUND", category: "ConsignmentType", reference_1: "INBOUND") unless CategoryCode.where(name: "INBOUND", category: "ConsignmentType", reference_1: "INBOUND").present?
    CategoryCode.create(name: "OUTBOUND", category: "ConsignmentType", reference_1: "OUTBOUND") unless CategoryCode.where(name: "OUTBOUND", category: "ConsignmentType", reference_1: "OUTBOUND").present?
  end

  def down
    CategoryCode.where(name: "INBOUND", category: "ConsignmentType", reference_1: "INBOUND").delete_all
    CategoryCode.where(name: "OUTBOUND", category: "ConsignmentType", reference_1: "OUTBOUND").delete_all
  end
end
