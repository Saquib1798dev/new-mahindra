<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>

<xsl:template match="/invoice">
  <xsl:apply-templates mode="page-header" select="."/>
  <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
  <xsl:variable name="total-lr-charges" select="sum(transport-orders/transport-order/charges/lr-charge)"/>
  <xsl:variable name="total-detention-charges" select="sum(transport-orders/transport-order/charges/detention-charge)"/>
  <xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>
  <xsl:choose>
    <xsl:when test= "transport-orders-count &lt;= 15">
      <xsl:apply-templates mode="page-content-heading" select="."/>
      <table class="visible_table" style="width:200%">
        <xsl:apply-templates mode="page-content-details" select="transport-orders/transport-order"/>
        <tr style="font-size:8.2px;"><td colspan = "14" style="text-align:right;"><b>Total</b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-lr-charges, "##,##0.00")'/></b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-detention-charges, "##,##0.00")'/></b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - ($total-freight-charges + $total-lr-charges + $total-detention-charges), "##,##0.00")'/></b></td>
          <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>
        </tr>
        <tr>
          <td colspan="3"><b><xsl:choose>
        <xsl:when test="country-currency-code != 'Rs.'">
          <xsl:value-of select='country-currency-code'/>
        </xsl:when>
        <xsl:otherwise>
          Rupees
        </xsl:otherwise>
      </xsl:choose> in Words : </b></td>
          <td colspan='16'><xsl:value-of select='total-charge-in-words'/></td>
        </tr>
      </table>
      <xsl:apply-templates mode="page-footer" select="."/>
      <p style="text-align: right">Page 1 of 1</p>
    </xsl:when>
    <xsl:otherwise>
      <xsl:apply-templates mode="page-content-heading" select="."/>
      <xsl:for-each select="transport-orders/transport-order">
        <xsl:sort select="number"/>
        <table class="visible_table" style="width:200%">
          <xsl:apply-templates mode="page-content-details" select="."><xsl:with-param name="pos" select="position()"/></xsl:apply-templates>
          <xsl:if test= "position() = last()">
            <tr style="font-size:8.2px;"><td colspan = "14" style="text-align:right;"><b>Total</b></td>
              <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
              <td style="text-align:right;"><b><xsl:value-of select='format-number($total-lr-charges, "##,##0.00")'/></b></td>
              <td style="text-align:right;"><b><xsl:value-of select='format-number($total-detention-charges, "##,##0.00")'/></b></td>
              <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - ($total-freight-charges + $total-lr-charges + $total-detention-charges), "##,##0.00")'/></b></td>
              <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>
            </tr>
            <tr>
              <td colspan="3"><b><xsl:choose>
        <xsl:when test="country-currency-code != 'Rs.'">
          <xsl:value-of select='country-currency-code'/>
        </xsl:when>
        <xsl:otherwise>
          Rupees
        </xsl:otherwise>
      </xsl:choose> in Words : </b></td>
              <td colspan='14'><xsl:value-of select='../../total-charge-in-words'/></td>
            </tr>
          </xsl:if>
        </table>
        <xsl:if test= "position() mod 15 = 0 or position() = last()">
          <xsl:choose>
            <xsl:when test= "../../transport-orders-count mod 15 &lt; 10">
              <xsl:if test="position() = last()">
                <xsl:apply-templates mode="page-footer" select="."/>
              </xsl:if>
              <p style="text-align: right">Page<xsl:value-of select="ceiling(position() div 15)"/>of <xsl:value-of select="ceiling(../../transport-orders-count div 15)"/></p>
            </xsl:when>
            <xsl:otherwise>
              <xsl:if test="position() = last()">
                <xsl:apply-templates mode="page-footer" select="."/>
              </xsl:if>
              <p style="text-align: right">Page <xsl:value-of select="round(position() div 15)"/> of <xsl:value-of select="round(../../transport-orders-count div 15)"/></p>
            </xsl:otherwise>
          </xsl:choose>
          <p style="page-break-before: always"/>
          <xsl:if test= "position() != last()">
            <xsl:apply-templates mode="page-content-heading" select="../../."/>
          </xsl:if>
        </xsl:if>
      </xsl:for-each>
    </xsl:otherwise>
  </xsl:choose>
</xsl:template>

<xsl:template match="*" mode="page-footer">
  <table class="invisible_table" style="width:200%">
    <td>
      <table class="visible_table" style="width:101.5%">
        <tr>
          <td><b>Terms and Conditions :</b><br/>
  <p style="font-size: 7.4pt;">
    1.All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
    2.No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
    3.Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.
  </p><br/>
</td>
        </tr>
      </table>
    </td>
    <td>
      <table class="visible_table" style="width:101.5%">
        <tr>
          <td><b>Remarks: <br/><br/><br/><br/><br/><br/><br/></b></td>
        </tr>
      </table>
    </td>
    <td>
      <table class="visible_table" style="width:80%">
        <tr>
          <td colspan="2"><b>For, <xsl:value-of select="../../vendor-name"/><br/>
          <br/>  <br/>  <br/>
          Billing Incharge/Authorized Signatory</b></td>
        </tr>
        <tr>
          <td colspan="2"><b> <center>PAN: <xsl:value-of select="tin"/></center></b></td>
        </tr>
        <tr>
          <td><b>GST IN: <xsl:value-of select='vendor-gst-number'/></b></td>
          <td><b> STATE CODE: <xsl:value-of select="vendor-state-code"/></b></td>
        </tr>
      </table>
    </td>
  </table>
</xsl:template>

<xsl:template match="*" mode="page-header" >
  <table class="visible_table" style="width: 200%">
    <tr>
      <td colspan="3" style="vertical-align: middle; width:100%;">
        <b><center>INVOICE</center></b>
      </td>
    </tr>
    <tr>
      <td style="width:40%;">
        <center>
          <img src = "{logo}" width="200px" height="75px"></img>
        </center>
      </td>
      <td style="vertical-align: middle; width:30%;">
        <center>
          <b><xsl:value-of select="vendor-name"/></b><br/>
          <xsl:value-of select="vendor-address-text"/><br/>
          Email :<xsl:value-of select="vendor-user-email"/><br/>
          Tel : <xsl:value-of select="vendor-phone-number"/><br/>
        </center>
      </td>
      <td style="vertical-align: middle; width:30%;">
        <table class="visible_table" style="width:100%">
          <tr>
            <td colspan="4">
              <b>Party:</b>
              <center>
                <b><xsl:value-of select="customer-name"/></b><br/>
                <xsl:value-of select="vendor-address-text"/><br/>
                Email :<xsl:value-of select="customer-user-email"/><br/>
                Tel   : <xsl:value-of select="customer-phone-number"/><br/>
                GST   : <xsl:value-of select="customer-gst-number" /><br />
              </center>
            </td>
          </tr>
          <tr>
            <td>Invoice No: </td>
               <xsl:choose>
                 <xsl:when test="number != ''">
                   <td><xsl:value-of select='number'/></td>
                 </xsl:when>
                 <xsl:otherwise>
                   <td><xsl:value-of select='id'/></td>
                 </xsl:otherwise>
             </xsl:choose>
            <td>Date: </td>
            <td><xsl:value-of select="invoice-date"/></td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
  <div class="clear"></div>
</xsl:template->


<xsl:template match="*" mode="page-content-heading" >
  <table class="visible_table" style="width:200%">
    <tr style="font-size:8.5px;">
      <td style="width:15px;"><b>Sr. No</b></td>
      <td style="width:50px;"><b>Trip - LR#</b></td>
      <td style="width:50px;"><b>Booking Date</b></td>
      <td style="width:70px;"><b>Invoice#</b></td>
      <td style="width:50px;"><b>Ref1</b></td>
      <td style="width:70px;"><b>Vehicle#</b></td>
      <td style="width:70px;"><b>Vehicle Type</b></td>
      <td style="width:100px;"><b>From</b></td>
      <td style="width:100px;"><b>To</b></td>
      <td style="width:100px;"><b>Consignee</b></td>
      <td style="width:50px;"><b>Weight(kgs)</b></td>
      <td style="width:50px;"><b>Billable Weight (tonnes)</b></td>
      <td style="width:50px;"><b>Delivery date</b></td>
      <td style="width:30px;"><b>Delivery time</b></td>
      <td style="width:50px;"><b>Freight Charge</b></td>
      <td style="width:50px;"><b>LR Charge</b></td>
      <td style="width:50px;"><b>Detention charge</b></td>
      <td style="width:50px;"><b>Other Charges</b></td>
      <td style="width:50px;"><b>Total Charge</b></td>
    </tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="page-content-details" >
  <xsl:param name="pos"/>
  <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
  <xsl:variable name="lr-charge" select="translate(number(charges/lr-charge), 'aN', '0')"/>
  <xsl:variable name="detention-charge" select="translate(number(charges/detention-charge), 'aN', '0')"/>
  <xsl:variable name="total-charge" select="translate(number(total-charge), 'aN', '0')"/>
    <tr style="font-size:8.5px;">
      <td style="width:15px;"><xsl:choose>
        <xsl:when test= "../../transport-orders-count &lt; 26"><xsl:value-of select="position()"/></xsl:when>
        <xsl:otherwise><xsl:value-of select="$pos"/></xsl:otherwise>
      </xsl:choose></td>
      <td style="width:50px;">
        <xsl:choose>
          <xsl:when test="type = 'TripOrder'">
            <xsl:value-of select='trip-number'/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='number'/>
          </xsl:otherwise>
        </xsl:choose>
      </td>
      <td style="width:50px;">
        <xsl:value-of select="ready-for-pickup-at"/>
      </td>
      <td style="width:70px;"><xsl:value-of select='product-invoice-number'/></td>
      <td style="width:50px;"><xsl:value-of select='ref1'/></td>
      <td style="width:70px;"><xsl:value-of select='vehicle-number'/></td>
      <td style="width:70px;"><xsl:value-of select='truck-type'/></td>
      <td style="width:100px;"><xsl:value-of select='consignor-city'/></td>
      <td style="width:100px;"><xsl:value-of select='consignee-city'/></td>
      <td style="width:100px;"><xsl:value-of select='consignee-company-name'/></td>
      <td style="width:50px;"><xsl:value-of select='weight-in-kgs'/></td>
      <td style="width:50px;">
      <xsl:choose>
          <xsl:when test="weight-in-kgs > volumetric-weight-in-kgs">
            <xsl:value-of select='weight-in-kgs'/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='volumetric-weight-in-kgs'/>
          </xsl:otherwise>
        </xsl:choose>
      </td>
      <td style="width:50px;"><xsl:value-of select='delivered-at'/></td>
      <td style="width:30px;"><xsl:value-of select="substring-after(delivered-at-time, ' ')"/></td>
      <td style="text-align: right; width:50px;"><xsl:value-of select='format-number(($freight-charge), "#0.00")'/></td>
      <td style="text-align: right; width:50px"><xsl:value-of select='format-number(($lr-charge),"#0.00")'></td>
      <td style="text-align: right; width:50px;"><xsl:value-of select='format-number($detention-charge, "#0.00")'/></td>
      <td style="text-align: right; width:50px;"><xsl:value-of select="format-number($total-charge - ($freight-charge + $detention-charge + $lr-charge), '#0.00')"/></td>
      <td style="text-align: right; width:50px"><xsl:value-of select='format-number($total-charge, "#0.00")'></td>
    </tr>
    <xsl:if test= "type = 'TripOrder'">
      <xsl:variable name="trip-refernce" select="trip-number"/>
      <xsl:for-each select="lrs/lr">
        <tr style="font-size:8.5px;">
      <td style="width:15px;"></td>
      <td style="width:50px;">
        <xsl:choose>
          <xsl:when test="type = 'TripOrder'">
            <xsl:value-of select='trip-number'/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='$trip-refernce'/>-
            <xsl:value-of select='number'/>
          </xsl:otherwise>
        </xsl:choose>
      </td>
      <td style="width:50px;">
        <xsl:value-of select="ready-for-pickup-at"/>
      </td>
      <td style="width:70px;"><xsl:value-of select='product-invoice-number'/></td>
      <td style="width:50px;"><xsl:value-of select='ref1'/></td>
      <td style="width:70px;"><xsl:value-of select='vehicle-number'/></td>
      <td style="width:70px;"><xsl:value-of select='truck-type'/></td>
      <td style="width:100px;"><xsl:value-of select='consignor-city'/></td>
      <td style="width:100px;"><xsl:value-of select='consignee-city'/></td>
      <td style="width:100px;"><xsl:value-of select='consignee-company-name'/></td>
      <td style="width:50px;"><xsl:value-of select='weight-in-kgs'/></td>
      <td style="width:50px;">
      <xsl:choose>
          <xsl:when test="weight-in-kgs > volumetric-weight-in-kgs">
            <xsl:value-of select='weight-in-kgs'/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='volumetric-weight-in-kgs'/>
          </xsl:otherwise>
        </xsl:choose>
      </td>
      <td style="width:50px;">----</td>
      <td style="width:30px;">----</td>
      <td style="text-align: right; width:50px;">----</td>
      <td style="text-align: right; width:50px">----</td>
      <td style="text-align: right; width:50px;">----</td>
      <td style="text-align: right; width:50px;">----</td>
      <td style="text-align: right; width:50px">----</td>
    </tr>
      </xsl:for-each>
    </xsl:if>
<style>
  @media print{@page {size: landscape}}

  .page
      { width: 150%;
       -webkit-transform: rotate(-90deg);
       -moz-transform:rotate(-90deg);
       filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
      }

  table {
    width: 160%;
    margin: 0 0;
    border-collapse: collapse;
    border:1px solid #CCC;
    font-size: 8.5pt;
    page-break-inside:auto;
  }

  table {
    width: 160%;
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


