class AddSystemDocumentTypeForDeps < ActiveRecord::Migration
  def up
  	CategoryCode.create!(name: 'DEPS', category: "DocumentType", company_id: nil, reference_1: "DepsIncident") unless CategoryCode.where(name: 'DEPS', category: "DocumentType", reference_1: "DepsIncident").exists?
  end

  def down
  	CategoryCode.find_by_name("DEPS").try(:destroy) if CategoryCode.where(name: 'DEPS', category: "DocumentType", reference_1: "DepsIncident").exists?
  end
end
