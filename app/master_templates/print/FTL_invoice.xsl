<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="/invoice">
  <xsl:apply-templates mode="first-page" select="."/>
  <p style="page-break-before: always"/>
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-detention-charges" select="sum(transport-orders/transport-order/charges/detention-charge)"/>
    <xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>
    <xsl:choose>
      <xsl:when test= "transport-orders-count &lt;= 20">
        <xsl:apply-templates mode="second-page-heading" select="."/>
        <table class="visible_table" style='width:150%'>
        <xsl:apply-templates mode="second-page-details" select="transport-orders/transport-order"/>
          <tr style="font-size:8.2px;"><td colspan = "11" style="text-align:right;"><b>Total</b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>

            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-detention-charges, "##,##0.00")'/></b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - ($total-freight-charges + $total-detention-charges), "##,##0.00")'/></b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>
          </tr>
        </table>
        <p style="text-align: right">Page 1 of 1</p>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates mode="second-page-heading" select="."/>
        <xsl:for-each select="transport-orders/transport-order">
          <xsl:sort select="number"/>
          <table class="visible_table" style="width:150%">
            <xsl:apply-templates mode="second-page-details" select="."><xsl:with-param name="pos" select="position()"/></xsl:apply-templates>
          </table>
          <table class="visible_table" style="width:150%">
            <xsl:if test= "position() = last()">
              <tr style="font-size:8.2px;"><td colspan = "11" style="text-align:right;"><b>Total</b></td>
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
             
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-detention-charges, "##,##0.00")'/></b></td>
                <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - ($total-freight-charges + $total-detention-charges), "##,##0.00")'/></b></td>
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
    </xsl:choose>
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
    <table class="invisible_table"> 
      <tr>
        <td style="width:250px;"><b>Customer PAN No :</b></td>
        <td><xsl:value-of select='customer-tin'/></td>
      </tr>
      <tr>
        <td><b>Customer GST No :</b></td>
        <td><xsl:value-of select='customer-gst-number'/></td>
      </tr>
      <tr>
        <td><b>Place of Supply (City, State) :</b></td>
        <td><xsl:value-of select='customer-city-name'/>(Code :- <xsl:value-of select="customer-state-code"/>)</td>
      </tr>
      <tr>
        <td><b>Address of Delivery (City, State) :</b></td>
        <td><xsl:value-of select='vendor-city-name'/>(Code :- <xsl:value-of select="vendor-state-code"/>)</td>
      </tr>
      <tr>
        <td><b>GST payable under reverse charge :</b></td>
        <td><xsl:value-of select='gst-payable-under-reverse-charge'/></td>
      </tr>
    </table>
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
        <td><b>GST No :</b></td>
        <td><xsl:value-of select='vendor-gst-number'/></td>
      </tr>
      <tr>
        <td><b>Nature of Services :</b></td>
        <td><xsl:value-of select='contract-service-description'/></td>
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
  <b><xsl:choose>
        <xsl:when test="country-currency-code != 'Rs.'">
          <xsl:value-of select='country-currency-code'/>
        </xsl:when>
        <xsl:otherwise>
          Rupees
        </xsl:otherwise>
      </xsl:choose> : </b><u><xsl:value-of select='total-charge-in-words'/></u><br/><br/>
  <b>Terms and Conditions :</b><br/>
  <p style="font-size: 7.4pt;">
    1.All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
    2.No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
    3.Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
  </p><br/><br/>
  For <b><xsl:value-of select="vendor-name"/>.</b><br/><br/><br/><br/><br/><br/>
  (Authorised Signatory)<br/><br/>
  <p style="font-size: 9pt;">
    <b>Head Office address : </b><xsl:value-of select="service-provider-address-text"/><br/>
  </p>
</div>
  <div class="clear"></div>

</xsl:template>


<xsl:template match="*" mode="second-page-heading" >
  <table class="invisible_table" style='width:112%'>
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
  <table class="visible_table" style='width:150%'>
    <tr style="font-size:8.5px;">
      <td style="width:5%;"><b>Sr. No</b></td>
      <td style="width:9%;"><b>Trip-LR</b></td>
      <td style="width:9%;"><b>Product Invoice#</b></td>
      <td style="width:9%;"><b>Booking Date</b></td>
      <td style="width:10%;"><b>Truck Category</b></td>
      <td style="width:10%;"><b>Vehicle Number</b></td>
      <td style="width:4%;"><b>PCS</b></td>
      <td style="width:9%;"><b>Origin</b></td>
      <td style="width:10%;"><b>Destination</b></td>
      <td style="width:13%;"><b>Consignee</b></td>
      <td style="width:8%;"><b>Weight (KGS)</b></td>
      <td style="width:10%;"><b>Freight Charges</b></td>
      <td style="width:10%;"><b>Detention Charges</b></td>
      <td style="width:10%;"><b>Other Charges</b></td>
      <td style="width:10%;"><b>Total Charges</b></td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="second-page-details" >
  <xsl:param name="pos"/>
  <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
  <xsl:variable name="loading-charge" select="translate(number(charges/loading-charge), 'aN', '0')"/>
  <xsl:variable name="detention-charge" select="translate(number(charges/detention-charge), 'aN', '0')"/>
  <xsl:variable name="total-charge" select="translate(number(total-charge), 'aN', '0')"/>
    <tr style="font-size:8.5px;">
      <td style="width:5%;"><xsl:choose>
        <xsl:when test= "../../transport-orders-count &lt; 26"><xsl:value-of select="position()"/></xsl:when>
        <xsl:otherwise><xsl:value-of select="$pos"/></xsl:otherwise>
      </xsl:choose></td>
      <td style="width:9%;">
         <xsl:choose>
          <xsl:when test="type = 'TripOrder'">
            <xsl:value-of select='trip-number'/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='number'/>
          </xsl:otherwise>
        </xsl:choose>
       </td>
      <td style="width:9%;"><xsl:value-of select='product-invoice-number'/></td>
      <td style="width:9%;">
        <xsl:value-of select="created-at"/>
      </td>
      <td style="width:10%;"><xsl:value-of select="truck-type"/></td>
      <td style="width:10%;"><xsl:value-of select='vehicle-number'/></td>
      <td style="width:4%;"><xsl:value-of select='number-of-packages'/></td>
      <td style="width:9%;"><xsl:value-of select='consignor-city'/></td>
      <td style="width:10%;"><xsl:value-of select='consignee-city'/></td>
      <td style="width:13%;"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
      <td style="width:8%;"><xsl:value-of select='weight-in-kgs'/></td>
      <td style="text-align: right; width:10%;"><xsl:value-of select='$freight-charge'/></td>
      <td style="text-align: right; width:10%;"><xsl:value-of select='$detention-charge'/></td>
      <td style="text-align: right; width:10%;"><xsl:value-of select="format-number($total-charge - ($freight-charge + $detention-charge), '#0.00')"/></td>
      <td style="text-align: right; width:10%;"><xsl:value-of select='$total-charge'/></td>
    </tr>
    <xsl:if test= "type = 'TripOrder'">
      <xsl:variable name="trip-refernce-number" select="trip-number"/>
      <xsl:for-each select="lrs/lr">
        <tr style="font-size:8.5px;">
      <td style="width:5%;"></td>
      <td style="width:9%;"> <xsl:value-of select='$trip-refernce-number'/>-<xsl:value-of select='number'/></td>
      <td style="width:9%;"><xsl:value-of select='product-invoice-number'/></td>
      <td style="width:9%;">
        <xsl:value-of select="created-at"/>
      </td>
      <td style="width:10%;"><xsl:value-of select="truck-type"/></td>
      <td style="width:10%;"><xsl:value-of select='vehicle-number'/></td>
      <td style="width:4%;"><xsl:value-of select='number-of-packages'/></td>
      <td style="width:9%;"><xsl:value-of select='consignor-city'/></td>
      <td style="width:10%;"><xsl:value-of select='consignee-city'/></td>
      <td style="width:13%;"><font style="font-size: 7.5px;"><xsl:value-of select='consignee-company-name'/></font></td>
      <td style="width:8%;"><xsl:value-of select='weight-in-kgs'/></td>
      <td style="text-align: right; width:10%;"></td>
      <td style="text-align: right; width:10%;"></td>
      <td style="text-align: right; width:10%;"></td>
      <td style="text-align: right; width:10%;"></td>
    </tr>
    </xsl:for-each>
    </xsl:if>
    <style>
  @media print{@page {size: landscape}}
  .first
      {
      width: 100%;
      height: 700px;
      <!--padding: 40px 0px 0px 90px;-->
      <!--padding: 60px 0px 0px 90px;-->
      <!--border: solid 1px #000;-->
      -webkit-transform: rotate(-90deg);
      -moz-transform:rotate(-90deg);
      filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
      }
table {
    margin: 0 0;
    border-collapse: collapse;
    border:1px solid #CCC;
    font-size: 8.5pt;
    page-break-inside:auto;
  }

  table {
    margin: 0 0;
    border-collapse: collapse;
    border:1px solid #CCC;
    font-size: 8.5pt;
    page-break-inside:auto;
  }
  tr {
      border:none;
      page-break-inside:avoid; page-break-after:auto;
  }
  table.visible_table{
      table-layout: fixed;
      word-wrap:break-word;
  }
</style>
</xsl:template>

</xsl:stylesheet>

