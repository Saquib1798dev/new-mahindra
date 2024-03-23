<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="lr">
  <xsl:if test="invoice-number != ''">
    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Driver / POD Copy'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
    <xsl:apply-templates mode="dotted_line" select="."/>

    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Consignee Copy'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
    <!--<xsl:apply-templates mode="dotted_line" select="."/>-->
    <p style="page-break-before: always"/>
    <br />
    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Consignor Copy'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
    <xsl:apply-templates mode="dotted_line" select="."/>
    
    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Office Copy'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
  </xsl:if>
</xsl:template>

<xsl:template match="*" mode="copy_type">
  <xsl:param name="copy_type"/>
  <table class="visible_table">
    <tr>
      <td><xsl:if test="print-count &gt; 1">REPRINT</xsl:if></td>
      <td style="text-align: center; width: 100px;"><strong><xsl:value-of select="$copy_type"/></strong></td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="dotted_line">
  <br/>
  <hr style="border-top: dotted 1px;"/>
  <br/>
</xsl:template>


<xsl:template match="*" mode="details">
  <div style="height: 460px">
    <table class="visible_table">
      <tr>
        <td colspan="1" style=" padding-left: 2px; padding-right: 2px;">
          <left>
            <img src = "{logo}" width="90%" height="50%" ></img>
          </left>
        </td>
        <td colspan="3">
          <strong>
            <!--<xsl:value-of select='service-provider-name'/>-->
            Mahindra Logistics Ltd.
          </strong>
          <br/>
          Corp Off: <xsl:value-of select="service-provider-address-text"/>
          <br/>
          <xsl:if test="invoice-number != ''">
            <strong>PAN No.:</strong>
            <xsl:value-of select='pan-number'/>&#160;&#160;&#160;
            <strong>GSTIN:</strong>
            <xsl:value-of select="'27AAFCM2530H1ZO'"/>&#160;&#160;&#160;<br />
            <!--<strong>Service Tax No.:</strong>
            <xsl:value-of select="st-number"/>&#160;&#160;&#160;-->
            <strong>CIN No.:</strong>
            <xsl:value-of select="cst-number"/>
          </xsl:if>
        </td>
        <td colspan="4" style="vertical-align: middle; padding-left:5px; padding-right:5px;">
          <strong>
            <center>
              <img style="width:160px; height:25px;">
                <xsl:attribute name="src">
                  <xsl:value-of select='barcode-url'/>
                </xsl:attribute>
              </img>
            </center>
          </strong>
        </td>
      </tr>
    </table>
    <table class="visible_table">
    <tr>
      <td style="width: 13%; border-right: none; border-bottom:none; border-left:none;">
      <!--<td style="width: 13%;">-->
        <strong>Vehicle No.:</strong><br/>
        <strong>Vehicle Type.:</strong>
      </td>
      <td style="border-right: none; border-bottom:none; border-left:none; width: 15%;" colspan="2">
      <!--<td style="width: 15%;" colspan="2">-->
        <xsl:value-of select="vehicle-number-display"/><br/>
        <xsl:value-of select="truck-category"/>
      </td>
      <!--<td style="border-right: none; border-bottom:none; border-left:none; padding:0 0 0 35px;"></td>-->
      <td colspan="1" style="width: 40%;">
        <strong><center> 
	       <u>GOODS CONSIGNMENT NOTE<xsl:if test="shipper-id != 82 and outsourced-shipper-id != 82"> - Non Negotiable</xsl:if></u><br/> 
	      AT OWNER'S RISK
      </center></strong>
      </td>
      <td style="border-right: none; border-bottom:none; border-left:none; padding:0 15px;"></td>
      <td style="width: 20px;  border-right: none;">
       <strong>G.C.N.No.:</strong><br/>
       <strong>Date.:</strong>
      </td>
      <td colspan="2" style=" border-left: none; font-size: 8pt;"><center>
        <b><xsl:value-of select="number"/></b><br/>
        <xsl:value-of select="created-at"/></center>
      </td>
    </tr>
  </table><br/>
  <table class="invisible_table">
    <tr>
      <td>
        <strong>Consignor:</strong><br/>
        <xsl:if test="shipper-type = 'Shipper'"><br/></xsl:if>
        <strong>Address:</strong>
      </td>
      <td style="width: 40%; height: 55px;">
        <xsl:value-of select="consignor-company-name" /><br/>
        <xsl:if test="shipper-type = 'Shipper'">
           <b> A/c.</b> <xsl:value-of select='original-shipper-name'/><br/>
        </xsl:if>
        <xsl:value-of select="consignor-address-line1"/>,
        <xsl:value-of select="consignor-address-line2"/>,<!--<br/>-->
        <xsl:if test="consignor-address-line3 != ''">
          <xsl:value-of select="consignor-address-line3"/><br/>
        </xsl:if>
        <xsl:value-of select="consignor-city"/>,
        <xsl:value-of select="consignor-state"/>,
        PIN <xsl:value-of select="consignor-pin"/>.
      </td>
      <td></td>
      <td>
        <strong>Consignee:</strong><br/>
        <strong>Address:</strong>
      </td>
      <td style="width: 35%; height: 55px;">
        <xsl:value-of select="consignee-company-name" /><br/>
        <xsl:value-of select="consignee-address-line1"/>,
        <xsl:value-of select="consignee-address-line2"/>,<!--<br/>-->
        <xsl:if test="consignee-address-line3 != ''">
          <xsl:value-of select="consignee-address-line3"/><br/>
        </xsl:if>
        <xsl:value-of select="consignee-city"/>,
        <xsl:value-of select="consignee-state"/>,
        PIN <xsl:value-of select="consignee-pin"/>.
      </td>
      <td></td>
      <td style="width: 8%;">
        BA code<br/>
        <strong>From</strong><br/>
        <strong>To</strong>
      </td>
      <td style="width: 25%;"><b>
         <xsl:choose>
           <xsl:when test= "ftl-secondary-service-provider-code != ''"><xsl:value-of select="ftl-secondary-service-provider-code"/></xsl:when>
           <xsl:otherwise><xsl:value-of select="substring(ftl-secondary-service-provider-name,0,20)"/></xsl:otherwise>
         </xsl:choose><br/>
         <xsl:value-of select="consignor-city"/><br/>
         <xsl:value-of select="consignee-city"/></b>
      </td>
    </tr>
    <!--<tr>
      <td><b>Tin No:</b></td>
      <td><xsl:value-of select="tin-consignor"/></td>
      <td></td>
      <td><b>Tin No:</b></td>
      <td><xsl:value-of select="tin-consignee"/></td>
    </tr>-->
  </table>
  <table class="invisible_table">
    <tr>
      <td colspan="3"></td>
      <td style="text-align: right;">
       <strong>GST Payable by:</strong>&#160;&#160;
      </td>
      <td>
        <xsl:choose>
          <xsl:when test= "shipper-type != 'Shipper'"><xsl:value-of select="shipper-type"/></xsl:when>
          <xsl:otherwise>Consignor</xsl:otherwise>
        </xsl:choose>
      </td>
    </tr>
    <tr>
      <td>Volume:&#160;
        <xsl:if test="volume-in-cft != 0.0">
          <xsl:value-of select='format-number(volume-in-cft, "#0.00")'/>&#160;Cft
        </xsl:if>
      </td>
      <td style="text-align: right;">Gross Wt : &#160;
        <xsl:if test="weight !=0.0">
          <xsl:value-of select='format-number(weight, "#0.00")'/>&#160;<xsl:value-of select="weight-measure"/>
        </xsl:if>
      </td>
      <td style="text-align: right;">Chargeable Wt : &#160;
        <xsl:if test="chargable-weight !=0.0">
          <xsl:value-of select='format-number(chargable-weight, "#0.00")'/>&#160;<xsl:value-of select="weight-measure"/>
        </xsl:if>
      </td>
      <td style="text-align: right;"><strong>Freight:&#160;&#160;</strong></td><td><xsl:value-of select="payment-mode"/></td>
    </tr>
    <tr>
      <td colspan="3"></td>
      <td style="text-align: right;">
        <strong>Service Mode:&#160;&#160;</strong>
      </td>
      <td><xsl:value-of select="display-service-name"/></td>
    </tr>
  </table>
    Received the goods for transportation subject to the T&#38;Cs:
    <table class="visible_table">
    <tr>
      <td style="width: 30%"><strong>Invoice No</strong></td>
      <td style="width: 30%"><strong>Particulars of Goods (said to contain)</strong></td>
      <td style="width: 8%"><strong>No of Pkg</strong></td>
      <td><strong>Remarks</strong></td>
    </tr>
    <tr style="height: 50px;">
        <td><xsl:value-of select='invoice-number'/>&#160;</td>
        <td>
          <xsl:for-each select="lr-contents/lr-content/product-name[not(.=preceding::*)]">
            <xsl:value-of select="."/>,&#160;
          </xsl:for-each>
        </td>
        <td style="font-size: 7.5pt;"><xsl:value-of select="number-of-pieces"/></td>
        <td><xsl:value-of select="ref1"/></td>
    </tr>
  </table>
  <div class= "primary" style="padding:5px 7px;">
    <strong>Declared Value:</strong>&#160;&#8377;
    <u>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
    <xsl:if test="consignment-value !=''">
    <xsl:value-of select='format-number(consignment-value, "#0.00")'/>
    </xsl:if>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;</u><br/>
  <p style="font-size: 7pt;">
    I/We do hereby certify that the above particulars of goods consigned by me/us
    have been correctly entered into and the consignement is booked with
    full knowledge of the T&#38;Cs, which I/We accept.
  </p><br/>
  ______________________________________________<br/>
  Signature of Consignor, his Agent or Representative<br/><br/>
  ______________________________________________<br/>
  Signature of Booking Incharge for Mahindra Logistics Ltd.
    <xsl:variable name="serviceprovidername" select="service-provider-name"/>
    <xsl:if test="$serviceprovidername = 'MLL NETWORK'">
      (Network)
    </xsl:if>
  </div>
  <div class= "secondary" style="padding:5px;">
    <strong>Delivery Instruction :</strong><br/>
  <p style="font-size: 7pt;">
    Any duties or taxes if applicable on the consignment will be paid by the consignee at the time of delivery of consignment.
  </p>
  <table class="visible_table">
  <tr>
    <td colspan="4" style="text-align: center;">
      Proof of delivery
    </td>
  </tr>
  <tr>
    <td>Date.:</td>
    <td style="width: 50%;"></td>
    <td>Time.:</td>
    <td style="width: 40%;"></td>
  </tr>
  <tr style="height: 40px;">
    <td colspan="2">Received by (Name & Sign):</td>
    <td colspan="2">Remarks:</td>
  </tr>
  </table>
  </div>
  <div class="clear"></div>
  <br />
  <p style="font-size: 6pt;">
     The Terms and Conditions of this Goods Consignments Note are mentioned on <a href="http://www.mahindralogistics.com"><span style="color:blue"><u> http://www.mahindralogistics.com </u></span></a> ["T&#38;Cs"]. If you are unable to see the T&#38;Cs you may contact on<span style="color:red"> 1-800-258-6787</span>   .   All disputes are subject to Mumbai jurisdiction only
  </p>
  <br />  
  <p style="font-size: 7.5pt;">
    <strong>Regd. office:</strong> Mahindra Logistics  Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
  </p>
  <div class="clear"></div>
  </div>
  <style type="text/css">
    body {
        font-size:7.5pt;
         }
    td, th {
        <!--padding: 0px 0px;-->
        padding: 1px;
        }
  </style>

</xsl:template>

</xsl:stylesheet>
