require 'openssl'
require 'stringio'
require "time"
require 'fileutils'
require 'digest'
require 'base64'
# require 'byebug' Not necessary but useful

begin
    require 'origami'
rescue LoadError
    $: << File.join(__dir__, "../../lib")
    require 'origami'
end
include Origami
class LocalDigitalSignatureAdapter
  class << self
    def digital_signature_params
      @digital_signature_params ||= defined?(DIGITAL_SIGNATURE_PARAMS) && DIGITAL_SIGNATURE_PARAMS.try(:[], :local) || {}
    end

    def digital_signature_params_for(company_id)
      company_id.present? && digital_signature_params[company_id.to_s.to_sym] || digital_signature_params[:default].presence || {}
    end


    def fetch_pfx_password(company_id)
      password = digital_signature_params_for(company_id)[:pfx_password]
      raise ShipxException.new("password/passphrase missing from config. Please contact support",self) unless password.present?
      password
    end


    def document_types(company_id)
      document_types = digital_signature_params_for(company_id)[:document_types]
      Rails.logger.warn("No document type specified for digital signature") unless _document_types.present?
      document_types
    end
  end # class methods
  
  def initialize(company)
    @company = company
  end

  # additional_info has with keys: [:contact, :signed_by, :location]
  def sign_pdf(inputF, additional_info = {})
    current_company_folder_name = @company&.id.to_s
    raise ShipxException.new('Could not find folder to look for keys and certificates.', self) if current_company_folder_name.blank?
    
    inputfile = inputF.to_s
    @inputfile = String.new(inputfile)
    outputF = @inputfile.insert(inputfile.rindex("."),"_signed")

    Rails.logger.info("Extracting the keys and certificate from .pfx")
    pfx_file_path = digital_certificate_file_name
    validate_existence_of_keys_and_certs(pfx_file_path) # validate the existence of the keys folder and the pkcs12 file
    

    pkcs = OpenSSL::PKCS12.new(File.read(pfx_file_path), LocalDigitalSignatureAdapter.fetch_pfx_password(@company.id)) #hardcoding the passphrase for this test certificate
    raise ShipxException.new("Couldnt not fetch the pkcs12/pfx file for signing. Please contact support.", self) unless pkcs.present?

    key = OpenSSL::PKey::RSA.new(pkcs.key.to_pem)
    cert = OpenSSL::X509::Certificate.new(pkcs.certificate.to_pem)

    # Read input PDF
    pdf = Origami::PDF.read(inputfile)

    # page = pdf.get_page(pdf.pages.size) #sign on the last page
    #page = (additional_info[:customer]&.code&.eql?("IUTN")) ? pdf.get_page(pdf.pages.size) : pdf.get_page(1) # only solve in iutn
    page = (["IUTN", "FESOB"].include?(additional_info[:customer]&.code)) ? pdf.get_page(pdf.pages.size) : pdf.get_page(1) # only solve in iutn, fesob
    Rails.logger.info "Logger for the pages >> method: sign_pdf >> page_size: #{pdf.pages.size} customer: #{additional_info[:customer]&.inspect}"

    contact, signedby, location = extract_signature_details(additional_info, cert)

    reason = 'Sign document'
    date = Time.now.utc 

    width = 200.0
    height = 100.0
    x = page.MediaBox[2].to_f - width 
    # y = height
    # y = (additional_info[:customer]&.code&.eql?("IUTN")) ? 6.0 : height
    y =  (["IUTN", "FESOB"].include?(additional_info[:customer]&.code)) ? 6.0 : height
    size = 8
    Rails.logger.info "Using x: #{x}, y: #{y}, MediaBox: #{page.MediaBox.inspect}"
    caption="Signed By: #{signedby}\nLocation: #{location}\nDate: #{date} "

    Rails.logger.info("prepare the annotation data viz visible signature")
    #TODO- try to set the location of signature in the xslt
    annotation = get_annotation(width, height, x, y, size, caption)
    #Add annotation to the page, making it visible in the pdf
    page.add_annotation(annotation) 

    # Sign the PDF with the specified keys
    pdf.sign(cert, key,
      :method => 'adbe.pkcs7.detached',
      :annotation => annotation, 
      :location => location, 
      :contact => contact, 
      :reason => reason
    )
    pdf.save(outputF)
    outputF
  end

  def validate_existence_of_keys_and_certs(pkcs12_file_name)
  	#lets check if the directory exists and the private.secure.pem key exists and then do the following
    raise ShipxException.new("PKCS12 file not found for  #{@company&.name}", self) if !File.exist?(pkcs12_file_name) 
  end

  def extractCertificateDetails(cert)
    raise ShipxException.new("Certificate is not a X509 certificate", self) if !cert 
    certprops = OpenSSL::X509::Name.new(cert.issuer).to_a
    issuer = certprops.select { |name, data, type| name == "O" }&.first[1]
    location = certprops.select {|name, data, type| name == "L" || name == "C"}&.first[1]
    results = { 
        :valid_on => cert.not_before,
        :valid_until => cert.not_after,
        :issuer => issuer,
        :location => location
    }
    results
  end

  def get_annotation(width, height, x, y, size, caption)

    # prepare annotation data ( visible signature )
    
    questionMark = "% DSUnknown\n" +
    "q\n" +
    "1 G\n" +
    "1 g\n" +
    "0.1 0 0 0.1 9 0 cm\n" +
    "0 J 0 j 4 M []0 d\n" +
    "1 i \n" +
    "0 g\n" +
    "313 292 m\n" +
    "313 404 325 453 432 529 c\n" +
    "478 561 504 597 504 645 c\n" +
    "504 736 440 760 391 760 c\n" +
    "286 760 271 681 265 626 c\n" +
    "265 625 l\n" +
    "100 625 l\n" +
    "100 828 253 898 381 898 c\n" +
    "451 898 679 878 679 650 c\n" +
    "679 555 628 499 538 435 c\n" +
    "488 399 467 376 467 292 c\n" +
    "313 292 l\n" +
    "h\n" +
    "308 214 170 -164 re\n" +
    "f\n" +
    "0.44 G\n" +
    "1.2 w\n" +
    "1 1 0.4 rg\n" +
    "287 318 m\n" +
    "287 430 299 479 406 555 c\n" +
    "451 587 478 623 478 671 c\n" +
    "478 762 414 786 365 786 c\n" +
    "260 786 245 707 239 652 c\n" +
    "239 651 l\n" +
    "74 651 l\n" +
    "74 854 227 924 355 924 c\n" +
    "425 924 653 904 653 676 c\n" +
    "653 581 602 525 512 461 c\n" +
    "462 425 441 402 441 318 c\n" +
    "287 318 l\n" +
    "h\n" +
    "282 240 170 -164 re\n" +
    "B\n" +
    "Q\n";

    n0 = Annotation::AppearanceStream.new
    n0.Type = Origami::Name.new("XObject")
    n0.BBox = [ 0, 0, 100, 100 ]
    n0.Matrix = [ 1, 0, 0, 1, 0, 0 ]
    n0.set_indirect(true)
    n0.Resources = Resources.new
    n0.Resources.ProcSet = [Origami::Name.new("PDF"), Origami::Name.new("Text"),
                            Origami::Name.new("Text"), Origami::Name.new("ImageB"),
                            Origami::Name.new("ImageC"), Origami::Name.new("ImageI")]
    n0.draw_stream('% DSBlank')
      

    n1 = Annotation::AppearanceStream.new
    n1.Type = Origami::Name.new("XObject")
    n1.BBox = [ 0, 0, 100, 100 ]
    n1.Matrix = [ 1, 0, 0, 1, 0, 0 ]
    n1.set_indirect(true)
    n1.Resources = Resources.new
    n1.Resources.ProcSet = [Origami::Name.new("PDF"), Origami::Name.new("Text"),
                            Origami::Name.new("Text"), Origami::Name.new("ImageB"),
                            Origami::Name.new("ImageC"), Origami::Name.new("ImageI")]
    n1.draw_stream('% DSBlank')
    
    n3 = Annotation::AppearanceStream.new
    n3.Type = Origami::Name.new("XObject")
    n3.BBox = [ 0, 0, 100, 100 ]
    n3.Matrix = [ 1, 0, 0, 1, 0, 0 ]
    n3.set_indirect(true)
    n3.Resources = Resources.new
    n3.Resources.ProcSet = [Origami::Name.new("PDF"), Origami::Name.new("Text"),
                            Origami::Name.new("Text"), Origami::Name.new("ImageB"),
                            Origami::Name.new("ImageC"), Origami::Name.new("ImageI")]
    n3.draw_stream('% DSBlank')
    

    n2 = Annotation::AppearanceStream.new
    n2.Type = Origami::Name.new("XObject")
    n2.Resources = Resources.new
    n2.Resources.ProcSet = [Origami::Name.new("Text")]
    n2.set_indirect(true)
    n2.Matrix = [ 1, 0, 0, 1, 0, 0 ]
    n2.BBox = [ 0, 0, width, height ]
    n2.write(caption,x: size, y: (height/2)-(size/2), size: size)
    
    ##Sets the root dictionary element

    frm = Annotation::AppearanceStream.new
    frm.set_indirect(true)
    frm.Resources = Resources.new
    
    frm.Resources.ProcSet = [Origami::Name.new("PDF")]
    
    frm.Resources.add_xobject(n0, Origami::Name.new("n0"))
    frm.Resources.add_xobject(n1, Origami::Name.new("n1"))
    frm.Resources.add_xobject(n2, Origami::Name.new("n2"))
    frm.Resources.add_xobject(n3, Origami::Name.new("n3"))
    frm.Matrix = [ 1, 0, 0, 1, 0, 0 ]
    frm.BBox = [ 0, 0, width, height ]
    frm.draw_stream('q 1 0 0 1 0 0 cm /n0 Do Q')
    frm.draw_stream('q 1 0 0 1 0 0 cm /n1 Do Q')
    frm.draw_stream('q 1 0 0 1 0 0 cm /n2 Do Q')
    frm.draw_stream('q 1 0 0 1 0 0 cm /n3 Do Q')
    
    xo17 = Annotation::Widget::Signature.new
    xo17.Rect = Rectangle[ llx: x, lly: y, urx: x+width, ury: y+height ]
    xo17.F = Annotation::Flags::PRINT #sets the print mode on
    xo17.H = Annotation::Widget::Highlight::INVERT

    streamN = Annotation::AppearanceStream.new #.setFilter(:FlateDecode)
    streamN.set_indirect(true)
    streamN.BBox = [ 0, 0, width, height ]
    streamN.Resources = Resources.new
    streamN.Resources.ProcSet = [Origami::Name.new("PDF")]
    streamN.Resources.add_xobject(frm, Origami::Name.new("FRM"))
    streamN.Subtype = nil
    streamN.draw_stream('q 1 0 0 1 0 0 cm /FRM Do Q')
    
    xo17.set_normal_appearance(streamN)

    xo17
  end


  def can_digitally_sign?(invoice_doc_type)
    digitally_sign = LocalDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:sign_document]
    Rails.logger.warn("No value specified for digital signature sign document") unless digitally_sign.present?
    digitally_sign
    document_types = LocalDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:document_types]
    Rails.logger.warn("No document type specified for digital signature") unless document_types.present?
    digitally_sign && document_types.include?(invoice_doc_type)
  end

  def digital_certificate_file_name
    certificate = LocalDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:pfx_certificate]
    raise ShipxException.new("certificate missing from config. Please contact support",self) unless certificate.present?
    certificate
  end

  def extract_signature_details(additional_info, cert)
    details = extractCertificateDetails(cert) if cert.present?
    if details
      contact = details[:issuer]
      signedby = details[:issuer]
      location = details[:location]
    else
      additional_info = {} if additional_info.blank?
      user = additional_info[:user]
      contact = user&.employed_by&.name || @company.name
      signedby = user&.name
      location = user&.primary_facility&.city_name
    end
    [contact, signedby, location]
  end
end
