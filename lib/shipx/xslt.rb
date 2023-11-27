module ShipX
  class Xslt
    attr_reader :xslt

    def initialize(xslt_file_name)
      @xslt = Nokogiri::XSLT(File.read(xslt_file_name)) 
    end

    def apply_to(xml)
      return xml unless xslt.present?
      xslt.apply_to(xmlDoc(xml))
    end

    def transform(xml)
      return xml unless xslt.present?
      xslt.transform(xmlDoc(xml))
    end

    private 
    def xmlDoc(xml)
      return xml.is_a?(Nokogiri::XML::Document) ? xml : Nokogiri::XML(xml.to_s)
    end
  end
end

