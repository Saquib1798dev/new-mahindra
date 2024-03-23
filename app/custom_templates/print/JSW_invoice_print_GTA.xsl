<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:msxsl="urn:schemas-microsoft-com:xslt" xmlns:ext="http://exslt.org/common">
<xsl:output method="html"/>

<xsl:template match="/invoice">
  <xsl:apply-templates mode="first-page" select="."/>
  <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
  <xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>
  <xsl:apply-templates mode="second-page-heading" select="."/>
  <xsl:variable name="sortedcopy">
    <xsl:for-each select="transport-orders/transport-order">
      <xsl:sort select="challan-consignee-city"/>
      <xsl:sort select="dispatch-date"/>
      <xsl:sort select="vehicle-number"/>
      <xsl:copy-of select="current()"/>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="sorted_to" select="ext:node-set($sortedcopy)" />
  <xsl:for-each select="$sorted_to/transport-order">
    <xsl:sort select="challan-consignee-city"/>
    <xsl:sort select="dispatch-date"/>
    <xsl:sort select="vehicle-number"/>
    <table class="visible_table" style="width:160%">
      <xsl:apply-templates mode="second-page-details" select="."><xsl:with-param name="pos" select="position()"/></xsl:apply-templates>
      <xsl:if test= "position() = last()">
        <tr style="font-size:8.2px;"><td colspan = "13" style="text-align:right;"><b>Total</b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - $total-freight-charges, "##,##0.00")'/></b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>
        </tr>
      </xsl:if>
    </table>	
     <xsl:if test="not(challan-consignee-city = following-sibling::transport-order[1]/challan-consignee-city) or (position() mod 15 = 0)">
      <xsl:if test= "position() = last()"><p style="text-align: right">---- END ----</p></xsl:if>
      <p style="page-break-before: always"/><xsl:if test= "position() != last()"><xsl:apply-templates mode="second-page-heading" select="."/></xsl:if>
    </xsl:if>
  </xsl:for-each>

<style>

@media print{@page {size: landscape}}
.first
  { width: 100%;
    padding: 50px 0px 0px 160px;
   -webkit-transform: rotate(-90deg);
   -moz-transform:rotate(-90deg);
   filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
  }
</style>
</xsl:template>

<xsl:template match="*" mode="first-page" >
<div class="first">
  <table class="invisible_table">
    <tr>
      <td style="width:40%;">
        <center>
          <img src = "{logo}" width="200px" height="75px"></img>
        </center>
      </td>
      <td style="vertical-align: bottom;">
        <center><b>INVOICE</b></center>
      </td>
      <td style="vertical-align: middle; width:40%;">
      </td>
    </tr>
  </table>
  <div class="primary">
    <table class="invisible_table">
      <tr><td>To,</td></tr>
      <tr><td><u><xsl:value-of select="customer-name"/></u></td></tr>
      <tr><td><u><xsl:value-of select="customer-address-line1"/></u></td></tr>
      <tr><td><u><xsl:value-of select="customer-address-line2"/></u></td></tr>
      <tr><td><u><xsl:value-of select="customer-city-name"/>  <xsl:value-of select="customer-pin"/></u></td></tr>
    </table>
  </div>
  <div class="clear"></div>
  <div class="primary">
    <table class="invisible_table"> 
      <tr>
        <td><b>Customer PAN No :</b></td>
        <td><xsl:value-of select='customer-tin'/></td>
      </tr>
      <tr>
        <td><b>Customer Service Tax No :</b></td>
        <td><xsl:value-of select='customer-st-number'/></td>
      </tr>
    </table>
  </div>
  <div class="clear"></div>
  <hr style="border-top:"/>
  <div class="primary">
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
      </tr>
      <tr>
        <td><b>Invoice Date :</b></td>
        <td><xsl:value-of select='invoice-date'/></td>
      </tr>
    </table>
  </div>
  <div class="secondary">
    <table class="invisible_table">
      <tr>
        <td><b>PAN No :</b></td>
        <td><xsl:value-of select='tin'/></td>
      </tr>
      <tr>
        <td><b>Service Tax No :</b></td>
        <td><xsl:value-of select='st-number'/></td>
      </tr>
      <tr>
        <td><b>CIN No :</b></td>
        <td><xsl:value-of select='cst-number'/></td>
      </tr>
      <tr>
        <td><b>Nature of Services :</b></td>
        <td><b>Transportation of Goods by Road</b></td>
      </tr>
    </table>
  </div>
  <div class="clear"></div>
  <table class="visible_table">
    <tr>
      <td><center>SR. No.</center></td>
      <td style="width:70%;"><center>Description</center></td>
      <td><center>Rate</center></td>
      <td><center>Total Amount</center></td>
    </tr>      
      <xsl:for-each select="charges">
        <xsl:for-each select="*">
          <tr>
            <td><xsl:value-of select='position()'/></td>
            <td><b><xsl:value-of select='display-name'/></b></td>
            <td style="text-align:right;">
              <xsl:if test="is-tax-line = 'true'">
                <xsl:choose>
                  <xsl:when test= "display-name = 'Service Tax'"><xsl:value-of select='../../transport-orders/transport-order/tax-rate'/>%</xsl:when>
                  <xsl:when test= "display-name = ../../transport-orders/transport-order/charges-cess1-rate/name">
                    <xsl:value-of select='../../transport-orders/transport-order/charges-cess1-rate/rate'/>%
                  </xsl:when>
                  <xsl:when test= "display-name = ../../transport-orders/transport-order/charges-cess2-rate/name">
                    <xsl:value-of select='../../transport-orders/transport-order/charges-cess2-rate/rate'/>%
                  </xsl:when>
                </xsl:choose>
              </xsl:if>
            </td>
            <td style="text-align:right;"><xsl:value-of select='format-number(amount, "##,##0.00")'/></td>
          </tr>
        </xsl:for-each>
      </xsl:for-each>
    <tr>
      <td></td>
      <td><b>Total</b></td>
      <td></td>
      <td style="text-align:right;">
        <strong><xsl:value-of select='format-number(*/../total-charge, "##,##0.00")'/></strong>
      </td>
    </tr>
      <xsl:if test="../show-advance-paid = 'true'">
        <tr>
          <td></td>
          <td><strong>Advance Paid</strong></td>
          <td></td>
          <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-advance-paid, "##,##0.00")'/></strong></td>
        </tr>
        <tr>
          <td></td>
          <td><strong>Balance Payable</strong></td>
          <td></td>
          <td class="amount" style="text-align:right;"><strong><xsl:value-of select='format-number(../total-balance-payable, "##,##0.00")'/></strong></td>
         </tr>
      </xsl:if>
  </table>
  <br/>
  <b>Rupees : </b><u><xsl:value-of select='total-charge-in-words'/></u><br/><br/>
  <b>Terms and Conditions :</b><br/>
  <p style="font-size: 7.4pt;">
    1.All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
    2.No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
    3.Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
  </p><br/><br/>
  For <b><xsl:value-of select="vendor-name"/>.</b><br/><br/><br/><br/><br/><br/><br/>
  (Authorised Signatory)<br/><br/>
  <p style="font-size: 9pt;">
    <b>Head Office address : </b><xsl:value-of select="service-provider-address-text"/><br/>
    <b>Regd office address : </b>Mahindra Logistics  Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
  </p>
  <div class="clear"></div>
</div>

</xsl:template>


<xsl:template match="*" mode="second-page-heading" >
  <table class="invisible_table" style="width:160%">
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
  <table class="visible_table" style="width:160%">
    <tr style="font-size:8.5px;">
      <td style="width:15px"><b>Sr. No</b></td>
      <td style="width:70px"><b>JSW Invoice No</b></td>
      <td style="width:40px"><b>JSW Inv Date</b></td>
      <td style="width:70px"><b>Billing Doc No</b></td>
      <td style="width:45px"><b>Trip Number</b></td>
      <td style="width:85px"><b>Lr#/VHC#</b></td>
      <td style="width:55px"><b>Vehicle Number</b></td>
      <td style="width:50px"><b>Vehicle Type</b></td>
      <td style="width:20px"><b>PCS</b></td>
      <td style="width:40px"><b>From</b></td>
      <td style="width:40px"><b>To</b></td>
      <td style="width:65px"><b>Consignee</b></td>
      <td style="width:35px"><b>Weight (Tonnes)</b></td>
      <td style="width:40px"><b>Freight Charges</b></td>
      <td style="width:35px"><b>Other Charges</b></td>
      <td style="width:40px"><b>Total Charges</b></td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="second-page-details" >
  <xsl:param name="pos"/>
  <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
  <xsl:variable name="total-charge" select="translate(number(total-charge), 'aN', '0')"/>
    <tr style="font-size:8.5px;">
      <td style="width:15px"><xsl:value-of select="$pos"/></td>      
      <td style="width:70px"><xsl:value-of select='product-invoice-number'/></td>      
      <td style="width:40px">
      <xsl:if test= "type != 'TripOrder'">
        <xsl:variable name="Date" select="created-at"/>
        <xsl:value-of select="substring($Date,9,2)" /><xsl:value-of select="substring($Date,5,3)" />-<xsl:value-of select="substring($Date,0,5)" />
      </xsl:if>
      </td>
      <td style="width:70px"><xsl:value-of select='ref2'/></td>
      <td style="width:45px"><xsl:choose>
        <xsl:when test="type = 'AttachedVehicleOrder'"><xsl:choose>
            <xsl:when test="number != ''"><xsl:value-of select='number'/></xsl:when>
            <xsl:otherwise><xsl:value-of select='id'/></xsl:otherwise></xsl:choose>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select='trip-number'/></xsl:otherwise>
      </xsl:choose></td>
      <td style="width:85px">
        <xsl:if test= "type != 'TripOrder' and type != 'AttachedVehicleOrder'"><xsl:value-of select='number'/></xsl:if>
      </td>
      <td style="width:55px"><xsl:value-of select='vehicle-number'/></td>
      <td style="width:50px"><xsl:value-of select='truck-type'/></td>
      <td style="width:20px"><xsl:value-of select='number-of-packages'/></td>
      <td style="width:40px"><xsl:value-of select='consignor-city'/></td>
      <td style="width:40px"><xsl:value-of select='consignee-city'/></td>
      <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
      <td style="width:35px"><xsl:value-of select='weight-in-tonnes'/></td>
      <td style="text-align: right; width:40px;"><xsl:value-of select="format-number($freight-charge, '#0.00')"/></td>
      <td style="text-align: right; width:35px;"><xsl:value-of select="format-number($total-charge - $freight-charge, '#0.00')"/></td>
      <td style="text-align: right; width:40px;"><xsl:value-of select="format-number($total-charge, '#0.00')"/></td>
    </tr>
    <xsl:if test= "type = 'TripOrder'">
      <xsl:for-each select="lrs/lr">
        <tr style="font-size:8.5px;">
          <td style="width:15px"></td>      
          <td style="width:70px"><xsl:value-of select='product-invoice-number'/></td>      
          <td style="width:40px">
            <xsl:variable name="Date" select="created-at"/>
            <xsl:value-of select="substring($Date,9,2)" /><xsl:value-of select="substring($Date,5,3)" />-<xsl:value-of select="substring($Date,0,5)" />
          </td>
          <td style="width:70px"><xsl:value-of select='ref2'/></td>
          <td style="width:45px"></td>
          <td style="width:85px"><xsl:value-of select='number'/></td>
          <td style="width:55px"><xsl:value-of select='vehicle-number'/></td>
          <td style="width:50px"><xsl:value-of select='truck-type'/></td>
          <td style="width:20px"><xsl:value-of select='number-of-packages'/></td>
          <td style="width:40px"><xsl:value-of select='consignor-city'/></td>
          <td style="width:40px"><xsl:value-of select='consignee-city'/></td>
          <td style="width:65px"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
          <td style="width:35px"><xsl:value-of select='weight-in-tonnes'/></td>
          <td style="text-align: center; width:40px;">----</td>
          <td style="text-align: center; width:35px;">----</td>
          <td style="text-align: center; width:40px;">-----</td>
        </tr>
      </xsl:for-each>
    </xsl:if>

</xsl:template>

</xsl:stylesheet>
