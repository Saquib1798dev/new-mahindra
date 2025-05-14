<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="/invoice">
<xsl:apply-templates mode="first-page" select="."/>

    <p style="page-break-before: always"/>
      <br/>
      <table class="invisible_table">
      <tr>
        <xsl:for-each select="transport-orders/transport-order">
        <td>
          <xsl:if test="pod-attachment != ''">
          <img src = "{pod-attachment}" width="675px" height="1000px"></img><br/><br/>
          <p style="font-size: 13pt ;">&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                                       &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;
                                      <b> <xsl:value-of select='lr-number'/> : <xsl:value-of select='pod-file-name'/></b></p>
          </xsl:if>
        </td>
        </xsl:for-each>
      </tr>
    </table>

</xsl:template>

<xsl:template match="*" mode="first-page" >
<xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
    <xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>
 <div class="primary">
    <table class="invisible_table" > 
      <tr style="font-size:10px;"><td><b>MAHINDRA LOGISTICS LIMITED</b></td></tr>
      <xsl:if test="vendor-address-line1 != ''">
      <tr style="font-size:10px; line-height: 10px;"><td><b><xsl:value-of select="vendor-address-line1"/></b></td></tr>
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
      <tr style="font-size:10px;"><td><u><xsl:value-of select="customer-facility-name"/></u></td></tr>
       <xsl:if test="customer-address-line1 != ''">
     <!-- <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line1"/></td></tr> -->
      <xsl:choose>
        <xsl:when test="string-length(customer-address-line1) > 40">
          <tr style="font-size:10px;"><td><xsl:value-of select="substring(customer-address-line1,1,40)"/></td></tr> 
          <tr style="font-size:10px;"><td><xsl:value-of select="substring(customer-address-line1,41)"/></td></tr> 
        </xsl:when>
        <xsl:otherwise>
          <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line1"/></td></tr> 
        </xsl:otherwise>
      </xsl:choose> 
      </xsl:if>
      <xsl:if test="customer-address-line2 != ''">
      <xsl:choose>
        <xsl:when test="string-length(customer-address-line2) > 40">
          <tr style="font-size:10px;"><td><xsl:value-of select="substring(customer-address-line2,1,40)"/></td></tr>
          <tr style="font-size:10px;"><td><xsl:value-of select="substring(customer-address-line2,41)"/></td></tr> 
        </xsl:when>
        <xsl:otherwise>
          <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line2"/></td></tr> 
        </xsl:otherwise>
      </xsl:choose>
              <!--<tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line2"/></td></tr>-->
      </xsl:if>
      <xsl:if test="customer-address-line3 != ''">
      <xsl:choose>
        <xsl:when test="string-length(customer-address-line3) > 40">
          <tr style="font-size:10px;"><td><xsl:value-of select="substring(customer-address-line3,1,40)"/></td></tr>
          <tr style="font-size:10px;"><td><xsl:value-of select="substring(customer-address-line3,41)"/></td></tr> 
        </xsl:when>
        <xsl:otherwise>
          <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line3"/></td></tr> 
        </xsl:otherwise>
      </xsl:choose>	      
              <!--<tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line3"/></td></tr>-->
      </xsl:if>
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-city-name"/>-<xsl:value-of select="customer-pin"/></td></tr>
      <tr style="font-size:10px;"><td>STATE: <xsl:value-of select="customer-state"/>. STATE CODE: <xsl:value-of select="customer-state-code"/></td></tr>
    </table>
  </div>
  <xsl:if test="e-invoice-qrcode-url != ''">
    <div class="secondary">
      <table class="invisible_table" style="margin: -20px; margin-top: -18px; margin-left: -60px; margin-bottom: -53px;">
        <tr>
          <td style="width:20%;text-align: right;" >
            <img src = "{e-invoice-qrcode-url}" width="140px" height="140px"></img>
          </td>
        </tr>
      </table>
    </div>
  </xsl:if>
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
        <td><xsl:value-of select='vendor-city-name'/>(Code :- <xsl:value-of select="vendor-state-code"/>)</td>
      </tr>
      <tr style="font-size:10px;">
         <td><b>Address of Delivery(City, State)&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-city-name'/>(Code :- <xsl:value-of select="customer-state-code"/>)</td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>GST payable under reverse charge &#160; :</b></td>
         <xsl:if test="gst-payable-under-reverse-charge = 'true'"><td>NO</td></xsl:if>
         <xsl:if test="gst-payable-under-reverse-charge = 'false'"><td>YES</td></xsl:if>
      </tr>
      <xsl:if test="e-invoice-number != ''">
        <tr style="font-size:10px;">
          <td><b>E-Invoice Number&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;:</b></td>
          <td><xsl:value-of select='e-invoice-number'/></td>
        </tr>
      </xsl:if>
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
        <td><xsl:value-of select='customer-facility-name'/></td>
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
      <xsl:choose>
        <xsl:when test="nature-of-service != ''">
          <tr style="font-size:10px;">
            <td><b>Nature of Services &#160;:</b></td>
            <td><b><xsl:value-of select="nature-of-service"/></b></td>
          </tr>
        </xsl:when>
        <xsl:otherwise>
          <tr style="font-size:10px;">
            <td><b>Nature of Services &#160;:</b></td>
            <td><b>Transportation of Goods by Road</b></td>
          </tr>
        </xsl:otherwise>
      </xsl:choose>
      <tr style="font-size:10px;">
        <td><b>HSN &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='hsn-sac-number'/></td>
      </tr>
    </table>
  </div>
  <div class="clear"></div>
  <p style="font-size:10px;">Being the transportation charges of your <xsl:value-of select="transport-orders/transport-order/inv-ref-count"/> Vehicles Ex
	  <xsl:value-of select="transport-orders/transport-order/consignor-city"/> to  <xsl:value-of select="transport-orders/transport-order/consignee-city"/></p>

  <div class="clear"></div>
  <table class="visible_table">
    <tr style="font-size:8.5px;">
      <td style="width:28px;"><b>STA / DC No</b></td>
      <td style="width:41px;"><b>STA / DC Date</b></td>
      <td style="width:15px;"><b>LR No</b></td>
      <td style="width:38px;"><b>LR Date</b></td>
      <td style="width:41px;"><b>Date of Delivery</b></td>
      <td style="width:10px;"><b>Model</b></td>
      <td style="width:10px;"><b>Vehicle Sr.No</b></td>
   <!--   <td style="width:75px;"><b>Consignee Name</b></td> -->
      <td style="width:5px;"><b>Destination City</b></td>
      <td style="width:5px;"><b>Total Amount</b></td>
    </tr>
    <!--<xsl:for-each select="transport-orders/transport-order">
      <xsl:for-each select="product-details/product-detail">
      <tr style="font-size:8px;">
        <td><xsl:value-of select='delivery-order-number'/> / <xsl:value-of select='invoice-number'/> </td>
        <td><xsl:value-of select='invoice-date'/></td>
        <td><xsl:value-of select='lr-number'/></td>
        <td><xsl:value-of select='../../dispatch-date'/></td>
        <td><xsl:value-of select='../../date-of-delivery'/></td>
	<td><xsl:value-of select='substring(product-category-name, string-length(product-category-name) - 13)'/></td>
        <td><xsl:value-of select='substring(inventory-reference, string-length(inventory-reference) - 7)'/></td>
        <td><xsl:value-of select='../../consignee-city'/></td>
        <td style="text-align: right;">
          <xsl:choose>
            <xsl:when test="forward_transportation_charges_per_unit">
              <xsl:value-of select="forward_transportation_charges_per_unit"/>
            </xsl:when>
            <xsl:when test="main_forward_transportation_charges_per_unit">
              <xsl:value-of select="main_forward_transportation_charges_per_unit"/>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="rate"/>
            </xsl:otherwise>
          </xsl:choose>
        </td>
      </tr>
    </xsl:for-each>
   </xsl:for-each> -->

   <xsl:for-each select="transport-orders/transport-order">
	  <xsl:choose>
	    <!-- Case when product-details are present -->
	    <xsl:when test="product-details/product-detail">
	      <xsl:for-each select="product-details/product-detail">
	        <tr style="font-size:8px;">
	          <td><xsl:value-of select='delivery-order-number'/> / <xsl:value-of select='invoice-number'/> </td>
		        <td><xsl:value-of select='invoice-date'/></td>
		        <td><xsl:value-of select='lr-number'/></td>
		        <td><xsl:value-of select='../../dispatch-date'/></td>
		        <td><xsl:value-of select='../../date-of-delivery'/></td>
						<td><xsl:value-of select='substring(product-category-name, string-length(product-category-name) - 13)'/></td>
		        <td><xsl:value-of select='substring(inventory-reference, string-length(inventory-reference) - 7)'/></td>
		        <td><xsl:value-of select='../../consignee-city'/></td>
		    	  <!--<td><center><xsl:value-of select='substring-before(weight-per-unit,".")'/></center></td> -->
		        <!-- <td style="text-align: right;">
		          <xsl:value-of select="following-sibling::lr-charges/charge"/>
		        </td> -->
		        <td style="text-align: right;">
		          <xsl:choose>
		            <xsl:when test="forward_transportation_charges_per_unit">
		              <xsl:value-of select="forward_transportation_charges_per_unit"/>
		            </xsl:when>
		            <xsl:when test="main_forward_transportation_charges_per_unit">
		              <xsl:value-of select="main_forward_transportation_charges_per_unit"/>
		            </xsl:when>
		            <xsl:otherwise>
		              <xsl:value-of select="rate"/>
		            </xsl:otherwise>
		          </xsl:choose>
		        </td>
	        </tr>
	      </xsl:for-each>
	    </xsl:when>

	    <!-- Fallback: No product-details and type is Lr -->
	    <xsl:otherwise>
	      <xsl:if test="@type='Lr'">
	        <tr style="font-size:8px;">
	          <td><xsl:value-of select='number'/> / <xsl:value-of select='product-invoice-number'/></td>
	          <td><xsl:value-of select='invoice-date'/></td>
	          <td><xsl:value-of select='number'/></td>
	          <td><xsl:value-of select='dispatch-date'/></td>
	          <td><xsl:value-of select='date-of-delivery'/></td>
	          <td><xsl:value-of select='substring(lr-product-category-name, string-length(lr-product-category-name) - 13)'/></td>
	          <td><xsl:value-of select='substring(lr-inventory-reference, string-length(lr-inventory-reference) - 7)'/></td>
	          <td><xsl:value-of select='consignee-city'/></td>
	          <td style="text-align: right;">
	            <xsl:value-of select="rating-rule-freight-charge"/>
	          </td>
	        </tr>
	      </xsl:if>
	    </xsl:otherwise>
	  </xsl:choose>
	</xsl:for-each>

  </table>
  <table class="visible_table">

    <tr style="font-size:8.5px;">
      <td style="border-top: solid 1.2px #fff;"><b>Total</b></td>
      <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></td>
    </tr>
    <xsl:choose>
      <xsl:when test="other-charge != '' and other-charge !='0.0'">
      <tr style="font-size:8.5px;">
        <td><b>Other Charges</b></td>
        <td style="text-align:right;"><xsl:value-of select='other-charge'/></td>
      </tr>
     </xsl:when>
    </xsl:choose>

      <xsl:choose>
        <xsl:when test="charges/igst-tax/amount != '' and charges/igst-tax/amount !='0.0'">
    <tr style="font-size:8.5px;">
       <td><b>IGST (Integrated Tax)&#160;<xsl:value-of select='charges/igst-tax/igst-percentage'/>%</b></td>
        <td style="text-align: right;"><xsl:value-of select='charges/igst-tax/amount'/></td>
     </tr>
    </xsl:when>
     </xsl:choose> 
     <xsl:choose>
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
              <xsl:when test="charges/igst-tax/amount != '' and charges/igst-tax/amount !='0.0' or cgst-amount != '' and cgst-amount !='0.0' or sgst-amount != '' and sgst-amount !='0.0'"> 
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
      </xsl:choose> : </b><u><xsl:value-of select='total-charge-in-words'/></u><br/> <!--
  <p style="font-size: 8.6pt; line-height: 1.4em;"><span style="color:red;">Remarks - Customer is not liabile to pay GST under Reverse Charge since Mahindra Logistics Limited being GTA supplier has opted to pay GST under
Forward Charge.</span></p> -->

  <b>Terms and Conditions :</b><br/>
  <p style="font-size: 7pt; line-height: 1.3em;"><b>
    1.All Payments by cheques / drafts in favor of "MAHINDRA LOGISTICS LIMITED" should be crossed to payees account.<br/>
    2.No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
    3.Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
  </b></p>

  <p style="font-size: 7pt; line-height: 1.3em;"><b>'I/We hereby declare that though our aggregate turnover in any preceding financial year from 2017-18 onwards is more than the aggregate turnover
    notified under sub-rule (4) of rule 48, we are not required to prepare an invoice in terms of the provisions of the said sub-rule'.<br/>
    'I/we have taken registration under the CGST Act 2017 and have exercised the option to pay tax on services of Goods Transport Agency in relation to
    transport of goods supplied by us during the Financial year <xsl:value-of select='invoice-date-fin-year'/> under forward charge'.</b></p>
  <br/>
  For <b>MAHINDRA LOGISTICS LIMITED.</b><br/><br/><br/><br/>
  (Authorised Signatory)<br/>
  <p style="font-size: 9pt; width:400px;">
    <b>Head Office address : </b><!--<xsl:value-of select="service-provider-address-text"/>-->Mahindra Logistics Limited 10th Floor, Arena Space, Plot No.20, JVLR Road, Near Majas Bus Depot, Jogeshwari (East), Mumbai - 400060<br/>
  </p>
  <div class="clear"></div>

<style type="text/css">
	<!--table.invisible_table {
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
}-->
table.invisible_table {
  font-size: 10px;
  border-collapse: collapse;
}

table.invisible_table td {
  padding: 0px; /* Adjust the padding as needed */
}

body {
  font: 10pt Calibri;
  margin-inline-start: 25px;
}
table.visible_table td {
  border-left: solid 1.2px #000;
  border-right: solid 1.2px #000;
  border-top: solid 1.2px #000;
  border-bottom: solid 1.2px #000;
}
table.visible_table {
  line-height: 7px;
}
</style>
</xsl:template>
</xsl:stylesheet>
                 
