<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="lr">
  <xsl:if test="invoice-number != ''">
    <xsl:choose>
      <xsl:when test="display-service-name = 'HNS-Air-Normal' and display-service-name = 'HNS-Air-Premium'">
        <xsl:apply-templates mode="copy_type" select=".">
          <xsl:with-param name="copy_type" select="'POD Copy'"/>
        </xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates mode="copy_type" select=".">
          <xsl:with-param name="copy_type" select="'Driver / POD Copy'"/>
        </xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates mode="details" select="."/>
    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Consignee Copy'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
    <!--<xsl:apply-templates mode="dotted_line" select="."/>-->
    <p style="page-break-before: always"/>
    <br/>
    <xsl:apply-templates mode="copy_type" select=".">
      <xsl:with-param name="copy_type" select="'Consignor Copy'"/>
    </xsl:apply-templates>
    <xsl:apply-templates mode="details" select="."/>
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
      <td style='width: 320px;'><xsl:if test="print-count &gt; 1">REPRINT</xsl:if></td>
      <td style="vertical-align: middle; text-align: center; width: 100px;"><strong><xsl:value-of select="$copy_type"/></strong></td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="barcode_block">
  <table class="visible_table" style="height:35px">
    <tr>
      <td style="vertical-align: middle; border-color: BLACK">
        <center>
          <img style="width:320px; height:25px;">
            <xsl:attribute name="src">
              <xsl:value-of select='barcode-url'/>
            </xsl:attribute>
          </img>
        </center>
      </td>
      <td style="width: 22%; vertical-align: middle">
        <p style="font-size: 6.5pt"><center><b>*PLEASE DO NOT SIGN OR STAMP ON THE BARCODE*</b></center></p>
      </td>
    </tr>
  </table>
</xsl:template>


<xsl:template match="*" mode="dotted_line">
  <br/><br/><br/><br/><br/>
  <hr style="border-top: dotted 1px;"/>
</xsl:template>


<xsl:template match="*" mode="details">
  <div style="height: 460px">
    <table class="visible_table">
      <tr>
        <td colspan="1" style=" padding-left: 2px; padding-right: 2px;">
          <left>
            <xsl:choose>
              <xsl:when test= "shipper-name = 'TIGER FREIGHT SERVICES PRIVATE LIMITED.' or original-shipper-name = 'TIGER FREIGHT SERVICES PRIVATE LIMITED.'">
                <table class="invisible_table">
                  <tr>
                    <td style="width:50%"><img src = "{logo}" width="85px" height="51px"></img></td>
                    <td><img src = "/theme/tiger/tiger_lr_print_logo.jpg" width="85px" height="51px" ></img></td>
                  </tr>
                </table>
              </xsl:when>
              <xsl:otherwise><img src = "{logo}" width="90%" height="50%" ></img></xsl:otherwise>
            </xsl:choose>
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
      </tr>
    </table>
    <table class="visible_table">
    <tr>
      <td style="width: 13%; border-right: none; border-bottom:none; border-left:none;">
        <xsl:if test="display-service-name != 'HNS-Air-Normal' or display-service-name != 'HNS-Air-Premium'">
          <strong>Vehicle No.:</strong><br/>
          <strong>Vehicle Type.:</strong>
        </xsl:if>
      </td>
      <td style="border-right: none; border-bottom:none; border-left:none; width: 15%;" colspan="2">
        <xsl:if test="display-service-name != 'HNS-Air-Normal' or display-service-name != 'HNS-Air-Premium'">
          <xsl:value-of select="vehicle-number-display"/><br/>
          <xsl:value-of select="truck-category"/>
        </xsl:if>
      </td>
      <!--<td style="border-right: none; border-bottom:none; border-left:none; padding:0 0 0 35px;"></td>-->
      <td colspan="1" style="width: 40%;">
        <strong><center> 
	       <u>
          <xsl:choose>
            <xsl:when test="display-service-name = 'HNS-Air-Normal' and display-service-name = 'HNS-Air-Premium'">
              WAYBILL
            </xsl:when>
            <xsl:otherwise>
              GOODS CONSIGNMENT NOTE
            </xsl:otherwise>
          </xsl:choose>
          <xsl:if test="shipper-id != 82 and outsourced-shipper-id != 82"> - Non Negotiable</xsl:if></u><br/> AT OWNER'S RISK
      </center></strong>
      </td>
      <td style="border-right: none; border-bottom:none; border-left:none; padding:0 15px;"></td>
      <td style="width: 20px;  border-right: none;">
        <xsl:choose>
          <xsl:when test="display-service-name = 'HNS-Air-Normal' and display-service-name = 'HNS-Air-Premium'">
            <strong>Waybill No.:</strong><br/>
          </xsl:when>
          <xsl:otherwise>
            <strong>G.C.N.No.:</strong><br/>
          </xsl:otherwise>
        </xsl:choose>
       <strong>Date.</strong>
      </td>
      <td colspan="2" style=" border-left: none; font-size: 7.5pt;"><center>
        <b><xsl:value-of select="number"/></b><br/>
        <xsl:choose>
        <xsl:when test= "confirmed-at != ''"><xsl:value-of select="confirmed-at"/></xsl:when>
        <xsl:otherwise><xsl:value-of select="lr-created-at"/></xsl:otherwise>
        </xsl:choose></center>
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
        <strong>User:</strong><br/>
        <strong>Phone:</strong><br/>
        <strong>Address:</strong>
      </td>
      <td style="width: 35%; height: 55px;">
        <xsl:value-of select="consignee-company-name" /><br/>
        <xsl:choose>
           <xsl:when test= "consignee-company-name != 'BAJAJ ELECTRICALS LIMITED'"><xsl:value-of select="consignee-name"/></xsl:when>
           <xsl:otherwise>NA</xsl:otherwise>
        </xsl:choose><br/>
        <xsl:choose>
           <xsl:when test= "consignee-company-name != 'BAJAJ ELECTRICALS LIMITED'"><xsl:value-of select="consignee-phone"/></xsl:when>
           <xsl:otherwise>9999999999</xsl:otherwise>
        </xsl:choose><br/>
        <!--NA<br/>9999999999<br/>-->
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
      <td style="width: 15%;">
        BA code<br/>
        <strong>From</strong><br/>
        <strong>To</strong><br />
        <strong>Seal No</strong>
      </td>
      <td style="width: 25%;"><b>
      <xsl:choose>
      <xsl:when test= "delivery-ba-code != ''"><xsl:value-of select="delivery-ba-code"/></xsl:when>
      <xsl:otherwise><xsl:value-of select="substring(delivery-ba-name,0,20)"/></xsl:otherwise>
      </xsl:choose><br/>
         <xsl:value-of select="consignor-city"/><br/>
         <xsl:value-of select="consignee-city"/><br />
         <xsl:value-of select="delivery-seal-number"/></b>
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
      <td>
        <xsl:choose>
          <xsl:when test="original-payment-mode = 'To Pay'">
            <b>Consignee</b>
          </xsl:when>
          <xsl:otherwise>
            <xsl:if test="display-service-name != 'HNS-Air-Normal' or display-service-name != 'HNS-Air-Premium'">
              <xsl:choose>
                <xsl:when test= "shipper-type != 'Shipper'">
                  <xsl:value-of select="shipper-type"/>
                </xsl:when>
                <xsl:otherwise>Consignor</xsl:otherwise>
              </xsl:choose>
            </xsl:if>
          </xsl:otherwise>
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
      <td style="text-align: right;"><strong>Freight:&#160;&#160;</strong></td>
      <!--<td><xsl:value-of select="payment-mode"/></td>-->
      <td>
        <!--<xsl:if test="original-payment-mode = 'To Pay'">
          <xsl:value-of select="original-payment-mode"/>
          </xsl:if>-->
        <xsl:choose>
          <xsl:when test="original-payment-mode = 'To Pay'">
            <span style="font-size: 8.5pt;"><b><xsl:value-of select="original-payment-mode"/></b></span>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="original-payment-mode"/>
          </xsl:otherwise>
        </xsl:choose>
      </td>
    </tr>
    <tr>
      <td colspan="3"></td>
      <td style="text-align: right;"><strong>Service Mode:&#160;&#160;</strong></td>
      <!--<td><xsl:value-of select="display-service-name"/></td>-->
      <td><xsl:value-of select="display-service-name"/>
        <xsl:if test="special-service-names != ''">
          &#160;<b>(&#160;<xsl:value-of select="special-service-names"/>)</b>
        </xsl:if>
      </td>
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
    <tr style="height: 40px;">
        <td>
        <xsl:variable name="ba-invoice">
          <xsl:for-each select="consignment-invoices/consignment-invoice">
            <xsl:if test="dealer-invoice-no != ''">
              <xsl:value-of select="dealer-invoice-no" />
              <xsl:if test="position() != last()">, </xsl:if>
            </xsl:if>
          </xsl:for-each>
        </xsl:variable>
          <xsl:choose>
            <xsl:when test="$ba-invoice != ''">
              <xsl:value-of select='$ba-invoice'/>&#160;
            </xsl:when>
            <xsl:otherwise>
               <xsl:value-of select='invoice-number'/>&#160;
             </xsl:otherwise>
           </xsl:choose> 
        </td>
        <td>
          <!--<xsl:for-each select="lr-contents/lr-content/actual-product-name[not(.=preceding::*)]">
            <xsl:value-of select="."/>,&#160;
          </xsl:for-each>-->
          Electrical Goods (as per attached Invoice)
        </td>
        <td style="font-size: 6.5pt;">
          <xsl:choose>
           <xsl:when test="pickable-units != 0">
             <xsl:value-of select="pickable-units"/> Cartons
           </xsl:when>
           <xsl:otherwise>
             <xsl:value-of select="number-of-pieces"/>
           </xsl:otherwise>
         </xsl:choose>
        </td>
        <td><xsl:value-of select="ref1"/></td>
    </tr>
  </table>
  <xsl:apply-templates mode="barcode_block" select="."/>
  <div class= "primary" style="padding:5px 7px;">
    <strong>Declared Value:</strong>&#160;&#8377;
    <u>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
	<xsl:choose>
            <xsl:when test="consignment-invoices/consignment-invoice/dealer-invoice-value !='' ">
              <xsl:value-of select="sum((consignment-invoices/consignment-invoice/dealer-invoice-value)[number(.) = number(.)])"/>
            </xsl:when>
            <xsl:otherwise>
               <xsl:value-of select='consignment-value'/>
             </xsl:otherwise>
      </xsl:choose>
    </xsl:if>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;</u><br/><br/>
  <p style="font-size: 6.5pt;text-align:left">
	  I/We do hereby certify that the above particulars of goods consigned by me/us<br/>
	  have been correctly entered into and the consignement is booked with<br/>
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
  <table class="visible_table" style='width: 340px;margin-top:-18em;float:right'>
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
  <tr style="height: 85px;">
    <td colspan="2">Received by (Name & Sign):</td>
    <td colspan="2">Remarks:</td>
  </tr>
  </table>

  <div class="clear"></div>
  <p style="font-size: 5.6pt;position: relative;top:-50px">
     The Terms and Conditions of this 
     <xsl:choose>
        <xsl:when test="display-service-name = 'HNS-Air-Normal' and display-service-name = 'HNS-Air-Premium'">
          waybill
        </xsl:when>
        <xsl:otherwise>
          Goods Consignments Note
        </xsl:otherwise>
      </xsl:choose>
     are mentioned on <a href="http://www.mahindralogistics.com"><span style="color:blue"><u> http://www.mahindralogistics.com </u></span></a> ["T&#38;Cs"]. If you are unable to see the T&#38;Cs you may contact on<span style="color:red"> 1-800-258-6787</span>   .   All disputes are subject to Mumbai jurisdiction only
  </p>
  <table class='invisible_table' style='height: 15px;position: relative;top:-50px'>
    <tr>
      <td style='vertical-align: middle; width: 400px;'>
        <p style="font-size: 5.6pt;">
          <strong>Regd. office:</strong> Mahindra Logistics  Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
        </p>
      </td>
      <td style='vertical-align: middle;'>
        <strong style="font-size: 5.6pt;">Driver's Name &#38; Sign:______________________________</strong>
      </td>
    </tr>
  </table>
  <style type="text/css">
    body {
        font-size:6.8pt;
        padding-left: 30px;
         }
    td, th {
        <!--padding: 0px 0px;-->
        padding: 1px;
        }
  </style>
</xsl:template>

</xsl:stylesheet>
