class AddSystemDocumentTypesCategoryCode < ActiveRecord::Migration
   def up
    ["Invoice","LR","Challan","Trip","Request","RFP","Response","Vehicle","Driver","Template"].each do |et|
       CategoryCode.create(name: "General",category: "DocumentType",reference_1: et ) if CategoryCode.where(name: "General",category: "DocumentType",reference_1: et).blank?
    end

    ["LR","Challan", "Trip"].each do |ref|
    CategoryCode.create(name: "POD",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "POD",category: "DocumentType",reference_1: ref).blank?
    CategoryCode.create(name: "POD BACKSIDE",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "POD BACKSIDE",category: "DocumentType",reference_1: ref).blank?
    CategoryCode.create(name: "EPOD",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "EPOD",category: "DocumentType",reference_1: ref).blank?
    CategoryCode.create(name: "SIGNATURE",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "SIGNATURE",category: "DocumentType",reference_1: ref).blank?
    CategoryCode.create(name: "INVOICE",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "INVOICE",category: "DocumentType",reference_1: ref).blank?
    end

    cc = CategoryCode.where(category: "DocumentType")
    return unless cc.present?
    
    ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      next if company_id.blank?
      ['Packing Slip', 'Vehicle Hire', 'Trip Sheet', 'Permit','Delivery Image', 'Lr Copy', 'COF', 'PO',
     'Weight Slip', 'Template Image', 'Pod Zip','Broker Slip' ].each do |name|
        CategoryCode.create(name: name,category: "DocumentType",reference_1: "Challan" ,company_id: company_id) if CategoryCode.where(name: name,category: "DocumentType",reference_1: "Challan",company_id: company_id).blank?
      end
      ['Packing Slip', 'Vehicle Hire', 'Trip Sheet', 'Permit', 'Weight Slip',
         'Delivery Image', 'Pod zip'].each do |name|
        CategoryCode.create(name: name,category: "DocumentType",reference_1: "Trip" ,company_id: company_id) if CategoryCode.where(name: name,category: "DocumentType",reference_1: "Trip",company_id: company_id).blank?
      end
      ['Packing slip', 'Delivery Image', 'Lr Copy', 'COF', 'PO', 'Pod Zip','Broker Slip'].each do |name|
        CategoryCode.create(name: name,category: "DocumentType",reference_1: "LR" ,company_id: company_id) if CategoryCode.where(name: name,category: "DocumentType",reference_1: "LR",company_id: company_id).blank?
      end
      ['License','Aadhar','PAN','Cancelled Cheque'].each do |name|
         CategoryCode.create(name: name,category: "DocumentType",reference_1: "Driver" ,company_id: company_id) if CategoryCode.where(name: name,category: "DocumentType",reference_1: "Driver",company_id: company_id).blank?      
      end
      ['PO','Vehicle Hire'].each do |name|
         CategoryCode.create(name: name,category: "DocumentType",reference_1: "Request" ,company_id: company_id) if CategoryCode.where(name: name,category: "DocumentType",reference_1: "Request",company_id: company_id).blank?      
      end
      ['Permit','REGN_CERTIFICATE','PAN','INSURANCE'].each do |name|
          CategoryCode.create(name: name,category: "DocumentType",reference_1: "Vehicle" ,company_id: company_id) if CategoryCode.where(name: name,category: "DocumentType",reference_1: "Vehicle",company_id: company_id).blank?            
      end
    end  

  end

  def down

    ["LR","Challan", "Trip"].each do |ref|
    CategoryCode.where(name: "POD",category: "DocumentType",reference_1: ref).map(&:destroy) if CategoryCode.where(name: "POD",category: "DocumentType",reference_1: ref).present?
    CategoryCode.where(name: "POD BACKSIDE",category: "DocumentType",reference_1: ref).map(&:destroy) if CategoryCode.where(name: "POD BACKSIDE",category: "DocumentType",reference_1: ref).present?
    CategoryCode.where(name: "EPOD",category: "DocumentType",reference_1: ref).map(&:destroy) if CategoryCode.where(name: "EPOD",category: "DocumentType",reference_1: ref).present?
    CategoryCode.where(name: "SIGNATURE",category: "DocumentType",reference_1: ref).map(&:destroy) if CategoryCode.where(name: "SIGNATURE",category: "DocumentType",reference_1: ref).present?
    CategoryCode.where(name: "INVOICE",category: "DocumentType",reference_1: ref).map(&:destroy) if CategoryCode.where(name: "INVOICE",category: "DocumentType",reference_1: ref).present?
    end
    CategoryCode.where(name: "General", category: 'DocumentType').map(&:destroy)


  end

end
