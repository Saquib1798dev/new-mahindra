<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="/invoice">
<xsl:apply-templates mode="first-page" select="."/>

<!--  <p style="page-break-before: always"/>
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
    <xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>
    <xsl:choose>
      <xsl:when test= "transport-orders-count &lt;= 20">
        <xsl:apply-templates mode="second-page-heading" select="."/>
        <table class="visible_table" style="width:105%">
        <xsl:apply-templates mode="second-page-details" select="transport-orders/transport-order"/>
          <tr style="font-size:8.2px;"><td colspan = "10" style="text-align:right;"><b>Total</b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-loading-charges, "##,##0.00")'/></b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-lr-charges, "##,##0.00")'/></b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - ($total-freight-charges + $total-loading-charges + $total-lr-charges), "##,##0.00")'/></b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>
          </tr>
        </table>
        <p style="text-align: right">Page 1 of 1</p>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates mode="second-page-heading" select="."/>
        <xsl:for-each select="transport-orders/transport-order">
          <xsl:sort select="number"/>
          <table class="visible_table" style="width:105%">
            <xsl:apply-templates mode="second-page-details" select="."><xsl:with-param name="pos" select="position()"/></xsl:apply-templates>
            <xsl:if test= "position() = last()">
              <tr style="font-size:8.2px;"><td colspan = "8" style="text-align:right;"><b>Total</b></td>
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-loading-charges, "##,##0.00")'/></b></td>
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-lr-charges, "##,##0.00")'/></b></td>
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - ($total-freight-charges + $total-loading-charges + $total-lr-charges), "##,##0.00")'/></b></td>
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>
              </tr>
            </xsl:if>
          </table>
          <xsl:if test= "position() mod 20 = 0 or position() = last()">
             <xsl:choose>
              <xsl:when test= "../../transport-orders-count mod 20 &lt; 10">
                <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 20)"/>of <xsl:value-of select="ceiling(../../transport-orders-count div 20)"/></p>
              </xsl:when>
              <xsl:otherwise>
                <p style="text-align: right">Page <xsl:value-of select="round(position() div 20)"/> of <xsl:value-of select="round(../../transport-orders-count div 20)"/></p>
              </xsl:otherwise>
            </xsl:choose>
            <p style="page-break-before: always"/>
            <xsl:if test= "position() != last()">
              <xsl:apply-templates mode="second-page-heading" select="../../."/>
            </xsl:if>
          </xsl:if>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose> -->
    
</xsl:template>

<xsl:template match="*" mode="first-page" >
<xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
    <xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>
 <div class="primary">
    <table class="invisible_table" >
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-name"/>-<xsl:value-of select="vendor-code"/></b></td></tr>
      <xsl:if test="vendor-address-line1 != ''">
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-address-line1"/></b></td></tr>
      </xsl:if>
      <xsl:if test="vendor-address-line2 != ''">
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-address-line2"/></b></td></tr>
      </xsl:if>
      <xsl:if test="vendor-address-line3 != ''">
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-address-line3"/></b></td></tr>
      </xsl:if>
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-city-name"/> - <xsl:value-of select="vendor-pin"/></b></td></tr>
      <tr style="font-size:10px;"><td><b>STATE: <xsl:value-of select="vendor-state"/>. STATE CODE: </b><b><xsl:value-of select="vendor-state-code"/></b></td></tr>
       <tr style="font-size:10px;"><td><b>Original for Recipient</b></td>
       </tr>
    </table>
  </div>
  <div class="secondary">
    <table class="invisible_table">
      <tr>
        <td style="width:40%;text-align: right;" >
          <img src = "{logo}" width="200px" height="75px"></img>
        </td>
      </tr> 
    </table>
  </div>
  <div class="clear"></div>

  <table class="invisible_table">
    <tr>
      <td>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;</td>
      <td style="vertical-align: bottom;">
        <center><b><u>TAX INVOICE</u></b></center>
      </td>
      <td>&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;</td>
      <!--<td>
        <img style="width:120px; height:25px; text-align: right;">
            <xsl:attribute name="src">
              <xsl:value-of select='e-invoice-qrcode-url'/>
            </xsl:attribute>
        </img>
      </td> -->
    </tr>
  </table>
 <div class="clear"></div>
  <div class="primary">
    <table class="invisible_table">
      <tr style="font-size:10px;"><td>To,</td></tr>
      <tr style="font-size:10px;"><td><u>MAHINDRA LOGISTICS LIMITED</u></td></tr>
       <xsl:if test="customer-address-line1 != ''">
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line1"/></td></tr>
      </xsl:if>
      <xsl:if test="customer-address-line2 != ''">
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line2"/></td></tr>
      </xsl:if>
      <xsl:if test="customer-address-line3 != ''">
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line3"/></td></tr>
      </xsl:if>
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-city-name"/>-<xsl:value-of select="customer-pin"/></td></tr>
      <tr style="font-size:10px;"><td>STATE: <xsl:value-of select="customer-state"/>. STATE CODE: <xsl:value-of select="customer-state-code"/></td></tr>
    </table>
  </div>
  <div class="clear"></div>
    <table class="invisible_table"> 
      <tr style="font-size:10px;">
        <td style="width:250px;"><b>Customer PAN No &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-pan-number'/></td>
      </tr>
      <tr style="font-size:10px;">
         <td><b>Customer GSTIN &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-gst-number'/></td>
      </tr>
      <tr style="font-size:10px;">
         <td><b> Place of Supply(City, State) &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
	 <td><xsl:value-of select='customer-city-name'/>(Code :- <xsl:value-of select="customer-state-code"/>)</td>
      </tr>
      <!--<tr style="font-size:10px;">
         <td><b>Address of Delivery(City, State)&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-city-name'/>(Code :- <xsl:value-of select="customer-state-code"/>)</td>
      </tr>-->
      <tr style="font-size:10px;">
        <td><b>GST payable under reverse charge &#160; :</b></td>
         <xsl:if test="gst-payable-under-reverse-charge = 'true'"><td>YES</td></xsl:if>
         <xsl:if test="gst-payable-under-reverse-charge = 'false'"><td>NO</td></xsl:if>
      </tr>
    </table>
  <div class="clear"></div>

  <div class="primary">
    <table class="invisible_table">
      <tr style="font-size:10px;">
        <td><b>Invoice No &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; : </b></td>
        <td><xsl:value-of select='number'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>Invoice Date &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='invoice-submitted-date'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>Logi Freight Ref No &#160;&#160;&#160;:</b></td>
        <td><xsl:value-of select='id'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>Logi Freight Ref Date :</b></td>
        <td><xsl:value-of select='invoice-date'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>Consignor &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
	<!--<td><xsl:value-of select='transport-orders/transport-order/consignor-company-name'/></td>-->
      </tr>
    </table>
  </div>
  
  <div class="secondary">
    <table class="invisible_table">
      <tr style="font-size:10px;">
        <td><b>PAN No&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='vendor-pan-no'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>GSTIN &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='vendor-gst-number'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>CIN No &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='cst-number'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>Nature of Services &#160;:</b></td>
        <td><b>Transportation of Goods by Road</b></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>HSN &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td>996511</td>
      </tr>
    </table>
  </div>
  <div class="clear"></div>
  <p style="font-size:10px;">Being the transportation charges of your <xsl:value-of select="transport-orders/transport-order/number-of-packages"/> Tractors Ex  <xsl:value-of select="transport-orders/transport-order/consignor-city"/> to  <xsl:value-of select="transport-orders/transport-order/consignee-city"/>  in Trailer No <xsl:value-of select="transport-orders/transport-order/vehicle-number"/></p>

  <div class="clear"></div>  
  <table class="visible_table">
    <tr style="font-size:8.5px;">
      <td style="width:28px;"><b>STA / DC No</b></td>
      <td style="width:41px;"><b>STA / DC Date</b></td>
      <td style="width:15px;"><b>LR No</b></td>
      <td style="width:38px;"><b>Reached Dest Date</b></td>
      <td style="width:41px;"><b>Date of Delivery</b></td>
      <td style="width:10px;"><b>SYIR No</b></td>
      <td style="width:10px;"><b>Model</b></td>
      <td style="width:10px;"><b>Tractor Sr.No</b></td>
      <td style="width:75px;"><b>Consignee Name</b></td>
      <td style="width:5px;"><b>Gross Weight</b></td>
      <td style="width:5px;"><b>Total Amount</b></td>
    </tr>
    <xsl:for-each select="transport-orders/transport-order">
      <xsl:for-each select="product-details/product-detail">
      <tr style="font-size:8px;">
        <td><xsl:value-of select='delivery-order-number'/> / <xsl:value-of select='invoice-number'/> </td>
        <td><xsl:value-of select='invoice-date'/></td>
        <td><xsl:value-of select='lr-number'/></td>
        <td><xsl:value-of select='reached-destination'/></td>
        <td><xsl:value-of select='../../date-of-delivery'/></td>
        <td><xsl:value-of select='../../trip-number'/></td>
	<td><xsl:value-of select='substring-after(product-category-name, "_")'/>
        <td><xsl:value-of select='inventory-reference'/></td>
        <td><xsl:value-of select='../../consignee-facility-name'/></td>
        <td><center><xsl:value-of select='substring-before(weight-per-unit,".")'/></center></td>
        <td style="text-align: right;"><xsl:value-of select="format-number(fc-per-unit,'#0.00')"/></td>
      </tr>
    </xsl:for-each>
   </xsl:for-each>
  </table>
  
   <table class="visible_table">
   
    <tr style="font-size:8.5px;">
      <td style="border-top: solid 1.2px #fff;"><b>Total</b></td>
      <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></td>
    </tr>
      <xsl:choose>
        <xsl:when test="igst-amount != '' and igst-amount !='0.0'">
    <tr style="font-size:8.5px;">
       <td><b>IGST (Integrated Tax)&#160;<xsl:value-of select='igst-percentage'/>%</b></td>
        <td style="text-align: right;"><xsl:value-of select='igst-amount'/></td>
     </tr>
    </xsl:when>
    <xsl:when test="cgst-amount != '' and cgst-amount !='0.0' or sgst-amount != '' and sgst-amount !='0.0'">
                    
    <tr style="font-size:8.5px;">
      <td><b>CGST (Central Tax)&#160;<xsl:value-of select='cgst-percentage'/>%</b></td>
      <td style="text-align: right;"><xsl:value-of select='cgst-amount'/></td>
    </tr>
    <tr style="font-size:8.5px;">
      <td><b>SGST (Service Tax)&#160;<xsl:value-of select='sgst-percentage'/>%</b></td>
      <td style="text-align: right;"><xsl:value-of select='sgst-amount'/></td>
    </tr>
   </xsl:when>
      </xsl:choose>
      <xsl:choose>
              <xsl:when test="igst-amount != '' and igst-amount !='0.0' or cgst-amount != '' and cgst-amount !='0.0' or sgst-amount != '' and sgst-amount !='0.0'">
    <tr style="font-size:8.5px;">
      <td><b>Total</b></td>
<!--      <td style="text-align: right;"><xsl:value-of select="sum(total-invoice-amount) + sum(cgst-amount) + sum(sgst-amount)"/></td>
    -->
    <td style="text-align: right;"><xsl:value-of select="total-charge"/></td>
    </tr>
      </xsl:when>
    </xsl:choose>
  </table>
  <b>
      <xsl:choose>
        <xsl:when test="country-currency-code != 'Rs.'">
          <xsl:value-of select='country-currency-code'/>
        </xsl:when>
        <xsl:otherwise>
          Rupees
        </xsl:otherwise>
      </xsl:choose> : </b><u><xsl:value-of select='total-charge-in-words'/></u><br/>
  <p style="font-size: 8.6pt; line-height: 1.4em;"><span style="color:red;">Remarks - Customer is not liabile to pay GST under Reverse Charge since <xsl:value-of select="vendor-name"/>  being GTA supplier has opted to pay GST under
Forward Charge.</span></p>
 
  <b>Terms and Conditions :</b><br/>
  <!--    <xsl:variable name="currentYear" select="format-date(current-date(), '[Y]')"/>

    <p style="font-size: 7pt; line-height: 1.3em;">
      <b>'I/We hereby declare that though our aggregate turnover in any preceding financial year from 2017-18 onwards is more than the aggregate turnover
      notified under sub-rule (4) of rule 48, we are not required to prepare an invoice in terms of the provisions of the said sub-rule'.<br/>
      'I/we have taken registration under the CGST Act 2017 and have exercised the option to pay tax on services of Goods Transport Agency in relation to
      transport of goods supplied by us during the Financial year <xsl:value-of select="$currentYear"/> under forward charge'.</b>
    </p>-->
  <p style="font-size: 7pt; line-height: 1.3em;"><b>
    1.All Payments by cheques / drafts in favor of <xsl:value-of select="vendor-name"/> should be crossed to payees account.<br/>
    2.No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
    3.Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
  </b></p>

  <p style="font-size: 7pt; line-height: 1.3em;"><b>'I/We hereby declare that though our aggregate turnover in any preceding financial year from 2017-18 onwards is more than the aggregate turnover
    notified under sub-rule (4) of rule 48, we are not required to prepare an invoice in terms of the provisions of the said sub-rule'.<br/>
    'I/we have taken registration under the CGST Act 2017 and have exercised the option to pay tax on services of Goods Transport Agency in relation to
    transport of goods supplied by us during the Financial year <xsl:value-of select='invoice-date-fin-year'/> under forward charge'.</b></p>
  <br/>
  For <b><xsl:value-of select="vendor-name"/>.</b><br/><br/><br/><br/>
  (Authorised Signatory)<br/>
 <!-- <p style="font-size: 9pt;">
    <b>Head Office address : </b><xsl:value-of select="service-provider-address-text"/>Mahindra Logistics Limited 10th Floor, Arena Space, Plot No.20, JVLR Road, Near Majas Bus Depot, Jogeshwari (East), Mumbai - 400060<br/>
  </p> -->
 
   <p style="font-size: 9pt;">
    <b>Head Office address : </b>
       <xsl:if test="vendor-address-line1 != ''">
         <xsl:value-of select="vendor-address-line1"/>, 
      </xsl:if>
      <xsl:if test="vendor-address-line2 != ''">
        <xsl:value-of select="vendor-address-line2"/>, 
      </xsl:if>
      <xsl:if test="vendor-address-line3 != ''">
        <xsl:value-of select="vendor-address-line3"/>, 
      </xsl:if>
      <xsl:value-of select="vendor-city-name"/> - <xsl:value-of select="vendor-pin"/>, <xsl:value-of select="vendor-state"/>.
    <br/>
  </p>

<style type="text/css">
table.invisible_table {
    line-height: 1px;
}
table.visible_table {
    line-height: 7px;
}
body{
  font: 10pt Calibri;
  margin-inline-start: 25px;
}

table.visible_table td {
    border-left: solid 1.2px #000;
    border-right: solid 1.2px #000;
    border-top: solid 1.2px #000;
    border-bottom: solid 1.2px #000;
}
</style>
</xsl:template>


<!--
<xsl:template match="*" mode="second-page-heading" >
  <table class="invisible_table">
    <tr>
      <td><b>Invoice # : </b></td>
      <xsl:choose>
        <xsl:when test="number != ''">
          <td><xsl:value-of select='number'/></td>
        </xsl:when>
        <xsl:otherwise>
          <td><xsl:value-of select='id'/></td>
        </xsl:otherwise>
      </xsl:choose>
      <td style="width:40%;"></td>
      <td><b>Invoice Date :</b></td>
      <td><xsl:value-of select='invoice-date'/></td>
    </tr>
  </table>
  <br/>
  <table class="visible_table" style="width:105%">
    <tr style="font-size:8.5px;">
      <td style="width:3%;"><b>Sr. No</b></td>
      <td style="width:9%;"><b>GCN#</b></td>
      <td style="width:9%;"><b>Booking Date</b></td>
      <td style="width:4.5%;"><b>PCS</b></td>
      <td style="width:9%;"><b>Orgin</b></td>
      <td style="width:10%;"><b>Destination</b></td>
      <td style="width:3%;"><b>OPA Km</b></td>
      <td style="width:3.5%;"><b>ODA Km</b></td>
      <td style="width:7%;"><b>Consignee</b></td>
      <td style="width:6%;"><b>Weight (KGS)</b></td>
      <td style="width:7%;"><b>Freight Charges</b></td>
      <td style="width:7%;"><b>Loading Charges</b></td>
      <td style="width:7%;"><b>LR Charges</b></td>
      <td style="width:7%;"><b>Other Charges</b></td>
      <td style="width:8%;"><b>Total Charges</b></td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="second-page-details" >
  <xsl:param name="pos"/>
  <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
  <xsl:variable name="loading-charge" select="translate(number(charges/loading-charge), 'aN', '0')"/>
  <xsl:variable name="lr-charge" select="translate(number(charges/lr-charge), 'aN', '0')"/>
  <xsl:variable name="total-charge" select="translate(number(total-charge), 'aN', '0')"/>
    <tr style="font-size:8.5px;">
      <td style="width:3%;"><xsl:choose>
        <xsl:when test= "../../transport-orders-count &lt; 26"><xsl:value-of select="position()"/></xsl:when>
        <xsl:otherwise><xsl:value-of select="$pos"/></xsl:otherwise>
      </xsl:choose></td>
      <td style="width:9%;"><xsl:value-of select='number'/></td>
      <td style="width:9%;">
        <xsl:value-of select="created-at"/>
      </td>
      <td style="width:4.5%;"><xsl:value-of select='number-of-packages'/></td>
      <td style="width:9%;"><xsl:value-of select='consignor-city'/></td>
      <td style="width:10%;"><xsl:value-of select='consignee-city'/></td>
      <td style="width:3%;"><xsl:value-of select='pickup-distance'/></td>
      <td style="width:3%;"><xsl:value-of select='delivery-distance'/></td>
      <td style="width:7%;"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
      <td style="width:6%;"><xsl:value-of select='weight-in-kgs'/></td>
      <td style="text-align: right; width:7%;"><xsl:value-of select='$freight-charge'/></td>
      <td style="text-align: right; width:7%;"><xsl:value-of select='$loading-charge'/></td>
      <td style="text-align: right; width:7%;"><xsl:value-of select='$lr-charge'/></td>
      <td style="text-align: right; width:7%;"><xsl:value-of select="format-number($total-charge - ($freight-charge + $loading-charge + $lr-charge), '#0.00')"/></td>
      <td style="text-align: right; width:8%;"><xsl:value-of select='$total-charge'/></td>
    </tr>

</xsl:template> -->

</xsl:stylesheet>
