<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="/invoice">
<xsl:apply-templates mode="first-page" select="."/>
  <div style="page-break-before: always;"></div>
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
    <xsl:variable name="total-detention-charge" select="sum(transport-orders/transport-order/charges/detention-charge)"/>
    <xsl:variable name="total-unloading-charge" select="sum(transport-orders/transport-order/charges/unloading-charge)"/>
    <xsl:variable name="total-miscellaneous-charges" select="sum(transport-orders/transport-order/charges/miscellaneous-charge)"/>
    <xsl:variable name="total-delivery-charges" select="sum(transport-orders/transport-order/charges/delivery-charge)"/>

    <xsl:variable name="delayed-placement-penalty" select="sum(transport-orders/transport-order/charges/delayed-placement-penalty)"/>
    <xsl:variable name="delayed-pickup-penalty" select="sum(transport-orders/transport-order/charges/delayed-pickup-penalty)"/>
    <xsl:variable name="pod-delivery-delay-penalty" select="sum(transport-orders/transport-order/charges/pod-delivery-delay-penalty)"/>
    <xsl:variable name="total-other-penalty" select="sum(transport-orders/transport-order/charges/other-penalty)"/>
    <xsl:variable name="damage-penalty" select="sum(transport-orders/transport-order/charges/damage-penalty)"/>
    <xsl:variable name="shortage-penalty" select="sum(transport-orders/transport-order/charges/shortage-penalty)"/>
    

    <xsl:variable name="total-additional-stop-charge" select="sum(transport-orders/transport-order/charges/additional-stop-charge)"/>
    <xsl:variable name="total-weight" select="sum(transport-orders/transport-order/product-details/product-detail/weight-per-unit)"/>
    <xsl:variable name="total-gds-charge" select="sum(transport-orders/transport-order/charges/GDS-Charge)"/>
    <xsl:variable name="total-plywood-charge" select="sum(transport-orders/transport-order/charges/Plywood-Charge)"/>
    
    <xsl:variable name="total-documentation-charge" select="sum(transport-orders/transport-order/charges/documentation-charge)"/>

    <xsl:variable name="total-charge-in-words" select='total-charge-in-words'/>

    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
    <xsl:variable name="total-pickup-charges" select="sum(transport-orders/transport-order/charges/pickup-charge)"/>
    <xsl:variable name="total-charges-sum" select="$total-freight-charges + $total-loading-charges + $total-unloading-charge + $total-delivery-charges + $total-detention-charge + $total-additional-stop-charge + $total-miscellaneous-charges + $total-other-penalty + $delayed-placement-penalty + $delayed-pickup-penalty + $pod-delivery-delay-penalty + $damage-penalty + $shortage-penalty + $total-lr-charges + $total-documentation-charge + $total-pickup-charges"/>

    <xsl:variable name="igst-charge-amount" select="igst-amount"/>
    <xsl:variable name="igst-percentage" select="igst-percentage"/>
    <xsl:variable name="sgst-charge-amount" select="sgst-amount"/>
    <xsl:variable name="sgst-percentage" select="sgst-percentage"/>
    <xsl:variable name="cgst-charge-amount" select="cgst-amount"/>
    <xsl:variable name="cgst-percentage" select="cgst-percentage"/>

    <xsl:variable name="unloading-charge-note" select="transport-orders/transport-order/charges/notes/unloading-charge"/>
    <xsl:variable name="loading-charge-note" select="transport-orders/transport-order/charges/notes/loading-charge"/>
    <xsl:variable name="freight-charge-note" select="transport-orders/transport-order/charges/notes/freight-charge"/>
    <xsl:variable name="gds-charge-note" select="transport-orders/transport-order/charges/notes/GDS-Charge"/>
    <xsl:variable name="lr-charge-note" select="transport-orders/transport-order/charges/notes/lr-charge"/>
    <xsl:variable name="misc-charge-note" select="transport-orders/transport-order/charges/notes/miscellaneous-charge"/>
    <xsl:variable name="detention-charge-note" select="transport-orders/transport-order/charges/notes/detention-charge"/>
    <xsl:variable name="plywood-charge-note" select="transport-orders/transport-order/charges/notes/Plywood-Charge"/>
    <xsl:variable name="delivery-charge-note" select="transport-orders/transport-order/charges/notes/delivery-Charge"/>
    <xsl:variable name="additional-charge-note" select="transport-orders/transport-order/charges/notes/additional-Charge"/>
    <xsl:variable name="penalty-charge-note" select="transport-orders/transport-order/charges/notes/penalty-Charge"/>




    <xsl:variable name="total-charges-with-tax" select="$total-charges-sum + $igst-charge-amount + $cgst-charge-amount + $sgst-charge-amount"/>
    
 <div class="primary">
    <table class="invisible_table" >
      <tr style="font-size:10px;"><td><b>MAHINDRA LOGISTICS LIMITED</b></td></tr>
      <xsl:if test="vendor-address-line1 != ''">
	      <!--<tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-address-line1"/></b></td></tr> -->
      <tr style="font-size:10px;line-height:12px;"><td><b><xsl:value-of select="vendor-address-line1"/></b></td></tr>
      </xsl:if>
      <xsl:if test="vendor-address-line2 != ''">
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-address-line2"/></b></td></tr>
      </xsl:if>
      <xsl:if test="vendor-address-line3 != ''">
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-address-line3"/></b></td></tr>
      </xsl:if>
      <tr style="font-size:10px;"><td><b><xsl:value-of select="vendor-city-name"/> (<xsl:value-of select="vendor-state-code"/>) - <xsl:value-of select="vendor-pin"/></b></td></tr>
      <!-- <tr style="font-size:10px;"><td><b>STATE: <xsl:value-of select="vendor-state"/>. STATE CODE: </b><b><xsl:value-of select="vendor-state-code"/></b></td></tr> -->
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
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line1"/></td></tr>
      </xsl:if>
      <xsl:if test="customer-address-line2 != ''">
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line2"/></td></tr>
      </xsl:if>
      <xsl:if test="customer-address-line3 != ''">
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-address-line3"/></td></tr>
      </xsl:if>
      <tr style="font-size:10px;"><td><xsl:value-of select="customer-city-name"/> (<xsl:value-of select="customer-state-code"/>) - <xsl:value-of select="customer-pin"/></td></tr>
      <!-- <tr style="font-size:10px;"><td>STATE: <xsl:value-of select="customer-state"/>. STATE CODE: <xsl:value-of select="customer-state-code"/></td></tr> -->
    </table>
  </div>
  <div class="clear"></div>
    <table class="invisible_table"> 
      <tr style="font-size:10px;">
        <td style="width:250px;"><b>Customer PAN No &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-pan-number'/></td>
      </tr>
      <tr style="font-size:10px;">
         <td><b>Customer GSTIN &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-gst-number'/></td>
      </tr>
      <tr style="font-size:10px;">
         <td><b> Place of Supply(City, State) &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-city-name'/>(Code :- <xsl:value-of select="customer-state-code"/>)</td>
      </tr>
      <tr style="font-size:10px;">
         <td><b>Address of Delivery(City, State)&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='customer-city-name'/>(Code :- <xsl:value-of select="customer-state-code"/>)</td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>GST payable under reverse charge &#160;&#160;&#160;&#160;&#160; :</b></td>
         <xsl:if test="gst-payable-under-reverse-charge = 'true'"><td>NO</td></xsl:if>
         <xsl:if test="gst-payable-under-reverse-charge = 'false'"><td>YES</td></xsl:if>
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
        <td><b>Vehicle Type &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='transport-orders/transport-order/truck-type'/></td>
      </tr>      
      <tr style="font-size:10px;">
        <td><b>Vehicle Number &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='transport-orders/transport-order/vehicle-number'/></td>
      </tr>
      <tr style="font-size:10px;">
        <td><b>Customer Ref No &#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;&#160;:</b></td>
        <td><xsl:value-of select='customer-ref-number'/></td>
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
      <tr style="font-size:10px;">
        <td><b>Type of Service &#160;&#160;&#160;&#160;&#160; :</b></td>
        <td><xsl:value-of select='transport-orders/transport-order/service-option'/></td>
      </tr>
    </table>
  </div>
  <div class="clear"></div>

  <div class="clear"></div>  
  <table class="visible_table">
    <tr style="font-size:8.5px;">
      <td style="width:15px;"><b>LR No</b></td>
      <td style="width:10px;"><b>Trip No</b></td>
      <td style="width:42px;"><b>LR. Date</b></td>
      <td style="width:15px;"><b>From</b></td>
      <td style="width:15px;"><b>To</b></td>
      <td style="width:42px;"><b>Reached Date</b></td>
      <td style="width:42px;"><b>Delivery Date</b></td>
      <td style="width:28px;"><b>Vendor Inv No</b></td>
      <td style="width:10px;"><b>Vendor Code</b></td>
      <td style="width:10px;"><b>Vendor Name</b></td>
      <td style="width:10px;"><b>PCS/GRN No</b></td>
      <td style="width:10px;"><b>Part No</b></td>
      <!-- <td style="width:10px;"><b>Part Name</b></td> -->
      <td style="width:5px;"><b>QTY</b></td>
      <td style="width:5px;"><b>Weight</b></td>
    </tr>
    <xsl:for-each select="transport-orders/transport-order">
      <xsl:for-each select="product-details/product-detail">
      <tr style="font-size:8px;">
        <td><xsl:value-of select='lr-number'/></td>
        <td>
          <xsl:choose>
            <xsl:when test="../../trip-number">
              <xsl:value-of select="../../trip-number"/>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="lr-trip-number"/>
            </xsl:otherwise>
          </xsl:choose>
        </td>
        <td><xsl:value-of select='../../dispatch-date'/></td>
        <td><xsl:value-of select='lr-consignor-city'/></td>
        <td><xsl:value-of select='lr-consignee-city'/></td>
        <td><xsl:value-of select='reached-destination-occurred-at'/></td>
        <td><xsl:value-of select='lr-delivery-date'/></td>
        <!--<td><xsl:value-of select='delivery-order-number'/> / <xsl:value-of select='invoice-number'/> </td>--> <!--old code #I1675 -->
        <td><xsl:choose>
          <xsl:when test="normalize-space(delivery-order-number) != '' or normalize-space(invoice-number) != ''">
            <xsl:value-of select="delivery-order-number"/>
            <xsl:text> / </xsl:text>
            <xsl:value-of select="invoice-number"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="lr-product-invoice-number"/>
          </xsl:otherwise>
        </xsl:choose>
        <td><xsl:value-of select='lr-consignor-facility-code'/></td>
        <td><xsl:value-of select='lr-consignor-company-name'/></td>
        <td><xsl:value-of select='pcs-grn-number'/></td>
        <td><xsl:value-of select='product-name'/></td>
        <!-- <td><xsl:value-of select='product-description'/></td> -->
        <td><xsl:value-of select='units'/></td>
        <!--<td><center><xsl:value-of select='substring-before(weight-per-unit,".")'/></center></td>--> <!--old code #I1675 -->
        <td><xsl:choose>
          <xsl:when test='substring-before(weight-per-unit,".") = "0"'>
            <xsl:value-of select="format-number(number(weight-per-unit), '0.00')"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='substring-before(weight-per-unit,".")'/>
          </xsl:otherwise>
        </xsl:choose></td>
      </tr>
    </xsl:for-each>
   </xsl:for-each>
  </table>
  
   <table class="visible_table">
    <!-- <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/> -->

    <tr style="font-size:8.5px;">
      <td style="border-top: solid 1.2px #fff;">Total Weight</td>
      <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-weight, "##,##0.00")'/></td>
    </tr>    
    <tr style="font-size:8.5px;">
      <td style="border-top: solid 1.2px #fff;">Freight Charge </td>
      <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></td>
    </tr>
    <xsl:if test="$total-loading-charges != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Loading Charge
          <xsl:if test="$loading-charge-note!=''">
            (<xsl:value-of select="$loading-charge-note"/>)
          </xsl:if></td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-loading-charges, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <xsl:if test="$total-unloading-charge != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Unloading Charge
          <xsl:if test="$unloading-charge-note!=''">
            (<xsl:value-of select="$unloading-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-unloading-charge, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <xsl:if test="$total-gds-charge != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">GDS Charge
          <xsl:if test="$gds-charge-note!=''">
            (<xsl:value-of select="$gds-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-gds-charge, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <xsl:if test="$total-delivery-charges != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Delivery Charge
          <xsl:if test="$delivery-charge-note!=''">
            (<xsl:value-of select="$delivery-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-delivery-charges, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <xsl:if test="$total-detention-charge != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Detention Charge
          <xsl:if test="$detention-charge-note!=''">
            (<xsl:value-of select="$detention-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-detention-charge, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <xsl:if test="$total-additional-stop-charge != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Additional Stop Charges
          <xsl:if test="$additional-charge-note!=''">
            (<xsl:value-of select="$additional-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-additional-stop-charge, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <!-- Documentation Charge -->
    
    <!-- <p><xsl:value-of select="$total-documentation-charge"/></p> -->
    <xsl:if test="$total-documentation-charge != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Documentation Charge
          <xsl:if test="$total-documentation-charge!=''">
            (<xsl:value-of select="$total-documentation-charge"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-documentation-charge, "##,##0.00")'/></td>
      </tr>
    </xsl:if>

    <xsl:if test="$total-pickup-charges != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Pickup Charge
          <xsl:if test="$total-pickup-charges!=''">
            (<xsl:value-of select="$total-pickup-charges"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-pickup-charges, "##,##0.00")'/></td>
      </tr>
    </xsl:if>

    <xsl:if test="$total-plywood-charge != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Plywood Charge
          <xsl:if test="$plywood-charge-note!=''">
            (<xsl:value-of select="$plywood-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-plywood-charge, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <xsl:if test="$total-miscellaneous-charges != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Miscellaneous Charge
          <xsl:if test="$misc-charge-note!=''">
            (<xsl:value-of select="$misc-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-miscellaneous-charges, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    <xsl:if test="$total-other-penalty != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px; color:red;">Other Penalty
          <xsl:if test="$penalty-charge-note!=''">
            (<xsl:value-of select="$penalty-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-other-penalty, "##,##0.00")'/></td>
      </tr>
    </xsl:if>

    <!-- <p><xsl:value-of select="$delayed-pickup-penalty"/></p> -->
    <xsl:if test="$delayed-pickup-penalty != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px; color:red;">Delayed Pickup Penalty
          <xsl:if test="$penalty-charge-note!=''">
            (<xsl:value-of select="$penalty-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($delayed-pickup-penalty, "##,##0.00")'/></td>
      </tr>
    </xsl:if>

    <!-- <p><xsl:value-of select="$delayed-placement-penalty"/></p> -->
    <xsl:if test="$delayed-placement-penalty != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px; color:red;">Delayed Placement Penalty
          <xsl:if test="$penalty-charge-note!=''">
            (<xsl:value-of select="$penalty-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($delayed-placement-penalty, "##,##0.00")'/></td>
      </tr>
    </xsl:if>
    

    <!-- <p><xsl:value-of select="$pod-delivery-delay-penalty"/></p> -->
    <xsl:if test="$pod-delivery-delay-penalty != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px; color:red;">POD Delivery Delay Penalty
          <xsl:if test="$penalty-charge-note!=''">
            (<xsl:value-of select="$penalty-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($pod-delivery-delay-penalty, "##,##0.00")'/></td>
      </tr>
    </xsl:if>


    <!-- <p><xsl:value-of select="$damage-penalty"/></p> -->
    <xsl:if test="$damage-penalty != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px; color:red;">Damage Penalty
          <xsl:if test="$penalty-charge-note!=''">
            (<xsl:value-of select="$penalty-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($damage-penalty, "##,##0.00")'/></td>
      </tr>
    </xsl:if>

    <!-- <p><xsl:value-of select="$shortage-penalty"/></p> -->
    <xsl:if test="$shortage-penalty != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px; color:red;">Shortage Penalty
          <xsl:if test="$penalty-charge-note!=''">
            (<xsl:value-of select="$penalty-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($shortage-penalty, "##,##0.00")'/></td>
      </tr>
    </xsl:if>

    <xsl:if test="$total-lr-charges != 0">
      <tr style="font-size:8.5px;">
        <td style="border-top: solid 1.2px #fff;">Lr Charge
          <xsl:if test="$lr-charge-note!=''">
            (<xsl:value-of select="$lr-charge-note"/>)
          </xsl:if> </td>
        <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><xsl:value-of select='format-number($total-lr-charges, "##,##0.00")'/></td>
      </tr>
    </xsl:if>

    <tr style="font-size:8.5px;">
      <td style="border-top: solid 1.2px  #fff;"><b>Taxable Value</b></td>
      <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><b><xsl:value-of select='format-number($total-charges-sum, "##,##0.00")'/></b></td>
    </tr>   

    <xsl:choose>
      <xsl:when test="$igst-charge-amount != '' and $igst-charge-amount !='0.0'">
        <tr style="font-size:8.5px;">
           <td><b>IGST (Integrated Tax)&#160;<xsl:value-of select='$igst-percentage'/>%</b></td>
            <td style="text-align: right;"><b><xsl:value-of select='format-number($igst-charge-amount, "##,##0.00")'/></b></td>
        </tr>
      </xsl:when>
      <xsl:when test="$cgst-charge-amount != '' and $cgst-charge-amount !='0.0' or $sgst-charge-amount != '' and $sgst-charge-amount !='0.0'">
        <tr style="font-size:8.5px;">
          <td><b>CGST (Central Tax)&#160;<xsl:value-of select='$cgst-percentage'/>%</b></td>
          <td style="text-align: right;"><b><xsl:value-of select='format-number($cgst-charge-amount, "##,##0.00")'/></b></td>
        </tr>
        <tr style="font-size:8.5px;">
          <td><b>SGST (Service Tax)&#160;<xsl:value-of select='$sgst-percentage'/>%</b></td>
          <td style="text-align: right;"><b><xsl:value-of select='format-number($sgst-charge-amount, "##,##0.00")'/></b></td>
        </tr>
      </xsl:when>
    </xsl:choose>

    <tr style="font-size:8.5px;">
      <td style="border-top: solid 1.2px #fff;"><b>Bill Amount</b></td>
      <td style="text-align: right; width: 90px;  border-top: solid 1.2px #fff;"><b><xsl:value-of select='format-number($total-charges-with-tax, "##,##0.00")'/></b></td>
    </tr>

<!--     <xsl:choose>
      <xsl:when test="igst-amount != '' and igst-amount !='0.0' or cgst-amount != '' and cgst-amount !='0.0' or sgst-amount != '' and sgst-amount !='0.0'">
        <tr style="font-size:8.5px;">
          <td><b>Total</b></td> -->
    <!--      <td style="text-align: right;"><xsl:value-of select="sum(total-invoice-amount) + sum(cgst-amount) + sum(sgst-amount)"/></td>
        -->
<!--         <td style="text-align: right;"><xsl:value-of select="total-charge"/></td>
        </tr>
      </xsl:when>
    </xsl:choose> -->
  </table>
  <b>
      <xsl:choose>
        <xsl:when test="country-currency-code != 'Rs.'">
          <xsl:value-of select='country-currency-code'/>
        </xsl:when>
        <xsl:otherwise>
          Rupees
        </xsl:otherwise>
      </xsl:choose> : </b><u><xsl:value-of select='$total-charge-in-words'/></u><br/>
  <p style="font-size: 8.6pt; line-height: 1.4em;"><span style="color:red;">Remarks - Customer is not liabile to pay GST under Reverse Charge since Mahindra Logistics Limited being GTA supplier has opted to pay GST under
Forward Charge.</span></p>
 
  <b>Terms and Conditions :</b><br/>
  <p style="font-size: 7pt; line-height: 1.3em;"><b>
    1.All Payments by cheques / drafts in favor of "MAHINDRA LOGISTICS LIMITED" should be crossed to payees account.<br/>
    2.No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
    3.Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
  </b></p>

  <p style="font-size: 7pt; line-height: 1.3em;"><b>'I/We hereby declare that though our aggregate turnover in any preceding financial year from 2017-18 onwards is more than the aggregate turnover
    notified under sub-rule (4) of rule 48, we are not required to prepare an invoice in terms of the provisions of the said sub-rule'.<br/>
    'I/we have taken registration under the CGST Act 2017 and have exercised the option to pay tax on services of Goods Transport Agency in relation to
    transport of goods supplied by us during the Financial year 2022-2023 under forward charge'.</b></p>
  <br/>
  For <b>MAHINDRA LOGISTICS LIMITED.</b><br/><br/><br/><br/>
  (Authorised Signatory)<br/>
  <p style="font-size: 9pt;">
    <b>Head Office address : </b><!--<xsl:value-of select="service-provider-address-text"/>-->Mahindra Logistics Limited 10th Floor, Arena Space, Plot No.20, JVLR Road, Near Majas Bus Depot, Jogeshwari (East), Mumbai - 400060<br/>
  </p>
  <div class="clear"></div>

<style type="text/css">
<!--table.invisible_table {
    line-height: 1px;
}-->
table.invisible_table td {
    padding: 0.5px; /* Adjust the padding as needed */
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

