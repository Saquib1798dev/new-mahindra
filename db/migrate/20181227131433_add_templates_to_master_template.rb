class AddTemplatesToMasterTemplate < ActiveRecord::Migration
  def up
  	tmp = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "Single Page PTL Invoice Print",file_name: "single_page_ptl_invoice.xsl")
  	unless tmp.present?
  		TemplateMaster.create(template_type: "print", template_name: "invoice_print", name: "Single Page PTL Invoice Print",file_name: "single_page_ptl_invoice.xsl")
  	end
  	tmp1 = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "PTL Invoice Print",file_name: "PTL_invoice.xsl")
  	unless tmp1.present?
  		TemplateMaster.create(template_type: "print", template_name: "invoice_print", name: "PTL Invoice Print",file_name: "PTL_invoice.xsl")
  	end
  	tmp2 = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "FTL Invoice Print",file_name: "FTL_invoice.xsl")
  	unless tmp2.present?
  		TemplateMaster.create(template_type: "print", template_name: "invoice_print", name: "FTL Invoice Print",file_name: "FTL_invoice.xsl")
  	end
  	tmp3 = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "Single Page FTL Invoice Print",file_name: "single_page_ftl_invoice.xsl")
  	unless tmp3.present?
  		TemplateMaster.create(template_type: "print", template_name: "invoice_print", name: "Single Page FTL Invoice Print",file_name: "single_page_ftl_invoice.xsl")
  	end
  end
  def down
  	tmp = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "Single Page PTL Invoice Print",file_name: "single_page_ptl_invoice.xsl")
  	if tmp.present?
  		tmp.first.destroy
  	end
  	tmp1 = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "PTL Invoice Print",file_name: "PTL_invoice.xsl")
  	unless tmp1.present?
  		tmp1.first.destroy
  	end
  	tmp2 = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "FTL Invoice Print",file_name: "FTL_invoice.xsl")
  	unless tmp2.present?
  		tmp2.first.destroy
  	end
  	tmp3 = TemplateMaster.where(template_type: "print", template_name: "invoice_print", name: "Single Page FTL Invoice Print",file_name: "single_page_ftl_invoice.xsl")
  	unless tmp3.present?
  		tmp3.first.destroy
  	end
  end
end
