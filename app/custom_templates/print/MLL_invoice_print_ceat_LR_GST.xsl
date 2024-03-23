<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:decimal-format name="coerce" NaN="0" />

<xsl:variable name="maxst">
  <xsl:for-each select="/invoice/transport-orders/transport-order/*[starts-with(local-name(), 'postion')]">
    <xsl:choose>
      <xsl:when test="/invoice/transport-orders/transport-order/lrs/lr/*[starts-with(local-name(), 'postion')]">
        <xsl:for-each select="/invoice/transport-orders/transport-order/lrs/lr/*[starts-with(local-name(), 'postion')]">
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise />
    </xsl:choose>
    <xsl:if test="position() = last()">
      <xsl:value-of select="."/>
    </xsl:if>
  </xsl:for-each>
</xsl:variable>

<xsl:variable name="maxsr">
  <xsl:for-each select="/invoice/transport-orders/transport-order/lrs/lr/*[starts-with(local-name(), 'postion')]">
    <xsl:if test="position() = 2">
      <xsl:value-of select="."/>
    </xsl:if>
  </xsl:for-each>
</xsl:variable>

<xsl:variable name="maxs">
    <xsl:value-of select="$maxst - $maxsr"/>
</xsl:variable>

<xsl:template match="/invoice">
    <xsl:apply-templates mode="first-page" select=".">
      <xsl:with-param name="invoicename" select='"Original for Recipient"'/>
    </xsl:apply-templates>
    <div class="clear"></div>
    <xsl:apply-templates mode="first-page" select=".">
      <xsl:with-param name="invoicename" select='"Duplicate for Supplier"'/>
    </xsl:apply-templates>
</xsl:template>



<xsl:template match="*" mode="first-page" >
  <xsl:param name="invoicename"/>
  <table class="invisible_table full_width" style="width:180%;"><!-- Updated 180 from 200 for bulk process -->
    <tr>
      <td style="vertical-align: bottom; width:80%;">
        <center style="font-size:12px;"><u><b><xsl:value-of select="$invoicename"/></b></u></center>
        <center style="font-size:15px;"><u><b><xsl:value-of select="proforma-invoice"/>TAX INVOICE </b></u></center>
      </td>
      <td style="float: top-right">
        <center>
          <img src = "{logo}" width="200px" height="80px"></img>
        </center>
      </td>
    </tr>
  </table>
  <div style="width:130%;">
    <xsl:apply-templates mode="first-page-head" select=".">
    </xsl:apply-templates>

    <div class="clear"></div>
  <div class="clear"></div>
  <div class="primary">
    <table class="invisible_table" style="width:130%;">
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
  <div class="secondary" style="float: right">
    <table class="invisible_table" >
      <td>
        <b>PO :</b>
      </td>
      <td>
       <xsl:choose>
          <xsl:when test="string-length(transport-orders/transport-order/ref1) > 0">
           <xsl:for-each select="transport-orders/transport-order">
              <xsl:value-of select="ref1"/> &#160;
            </xsl:for-each> 
          </xsl:when>
          <xsl:otherwise>
            <xsl:for-each select="transport-orders/transport-order/lrs/lr">
              <xsl:value-of select="ref1"/>&#160;
            </xsl:for-each>
          </xsl:otherwise>
        </xsl:choose>   
      </td>
    </table>
  </div> 
  </div>
  <div class="clear"></div>

    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <xsl:variable name="total-loading-charges" select="sum(transport-orders/transport-order/charges/loading-charge)"/>
    <xsl:variable name="total-unloading-charges" select="sum(transport-orders/transport-order/charges/unloading-charge)"/>
    <xsl:variable name="total-detention-charges" select="sum(transport-orders/transport-order/charges/detention-charge)"/>
    <xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>
    <xsl:variable name="total-cgst-tax" select="sum(transport-orders/transport-order/charges/cgst-tax)"/>
    <xsl:variable name="total-sgst-tax" select="sum(transport-orders/transport-order/charges/sgst-tax)"/>
    <!-- <xsl:variable name="total_sub" select='format-number($total-charges - ($total-freight-charges + $total-loading-charges + $total-lr-charges), "##,##0.00")'/> -->
    
    <xsl:apply-templates mode="second-page-head" select="."/>
    <xsl:for-each select="transport-orders/transport-order">
      <xsl:sort select="number"/>
        <xsl:apply-templates mode="second-page-details" select="."><xsl:with-param name="pos" select="position()"/></xsl:apply-templates>
        <xsl:if test= "position() = last()">
          <table class="visible_table" style="width:180%;"><!-- Updated 180 from 200 for bulk process -->
          <tr style="font-size: 9pt;" ><td colspan = "12" style="width:61.45%; text-align:right;"><b>Total</b></td>
           <td style="text-align: center; width:5%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
           <td style="text-align: center; width:5%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-loading-charges, "##,##0.00")'/></b></td>
           <td style="text-align: center; width:5.75%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-unloading-charges, "##,##0.00")'/></b></td>
           <td style="text-align: center; width:5.45%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-detention-charges, "##,##0.00")'/></b></td>
           <td style="text-align: center; width:4.8%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-charges - ($total-cgst-tax + $total-sgst-tax), "##,##0.00")'/></b></td>
          <td style="text-align: center; width:3.85%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-cgst-tax, "##,##0.00")'/></b></td>
           <td style="text-align: center; width:3.85%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-sgst-tax, "##,##0.00")'/></b></td>
           <td style="text-align: center; width:5.2%;  word-break: break-all;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>
          </tr>
        </table>
        </xsl:if>
      <xsl:if test= "position() = last()">
        <xsl:apply-templates mode="second-page-foot" select="/invoice">
        </xsl:apply-templates>
        <xsl:if test= "not(/invoice/transport-orders-count = 4)">
          <p style="page-break-before: always"/> 
        </xsl:if>
      </xsl:if>
    </xsl:for-each>  

    <style>
      @media print{@page {size: a4 landscape}}
      .first
      { width: 100%;
      height: 820px;
      padding: 70px 0px 0px 100px;
      border: solid 1px #000;
      -webkit-transform: rotate(-90deg);
      -moz-transform:rotate(-90deg);
      filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
      }
    </style>
</xsl:template>


<xsl:template match="*" mode="first-page-head" >
<div class="primary">
    <table class="invisible_table">
      <tr><td>To, </td></tr>
        <tr><td><b><u><xsl:value-of select="customer-name"/></u></b></td></tr>
        <tr><td><xsl:value-of select="customer-address-line1"/>, <xsl:value-of select="customer-address-line2"/>, 
        <xsl:value-of select="customer-city-name"/> - <xsl:value-of select="customer-pin"/></td></tr>
        <tr><td>State: <xsl:value-of select="customer-state"/>  State Code: <xsl:value-of select="customer-state-code"/><br/></td></tr>
    </table>
  </div>
  <div class="secondary" style="float: right">
    <table class="invisible_table">
        <tr><td></td></tr>
        <tr><td></td></tr>
        <tr><td></td></tr>
        <tr><td><b><u><xsl:value-of select="vendor-name"/></u></b></td></tr>
        <tr><td><xsl:value-of select="vendor-address-line1"/>, <xsl:value-of select="vendor-address-line2"/>, <xsl:value-of select="vendor-address-line3"/></td></tr>
        <tr><td><xsl:value-of select="vendor-city-name"/> - <xsl:value-of select="vendor-pin"/><br/></td></tr>
    </table>
  </div>
  <div class="clear"></div>
    <div class="primary" style="float: left">
        <table class="invisible_table" style="width:150%">
          <tr><td><b>PAN No :</b></td><td><xsl:value-of select='customer-tin'/></td></tr>
          <tr><td><b>GSTIN :</b></td><td><xsl:value-of select='customer-gst-number'/></td></tr>
          <tr><td><b>Place of Supply:</b></td><td><xsl:value-of select='customer-city-name'/></td></tr>
          <tr><td><b>GST payable under reverse charge:</b></td><td>NO</td></tr>
        </table>
    </div>
    <div style="float: right" class="secondary">
        <table class="invisible_table" style="width:150%" >
          <tr><td><b>PAN No :</b></td><td><xsl:value-of select='tin'/></td></tr>
          <tr><td><b>GSTIN :</b></td><td><xsl:value-of select='vendor-gst-number'/></td></tr>
          <tr><td><b>CIN No :</b></td><td><xsl:value-of select='cst-number'/></td></tr>
          <tr><td><b>Nature of Services :</b></td><td><b><xsl:value-of select='contract-service-description'/></b></td></tr>
          <tr><td><b>HSN / SAC :</b></td><td><xsl:value-of select='contract-service-code'/> <!--- <xsl:value-of select='contract-service-description'/>--></td></tr>
        </table>
    </div>
</xsl:template>

<xsl:template match="*" mode="second-page-foot" >
 <br/><b style="font-size: 9pt;">Rupees : </b><u>
    <xsl:value-of select='total-charge-in-words'/>
  </u><br/>
  <hr/>
  <table class="invisible_table" style="width:200%;">
    <tr><td>
    <u style="font-size: 9pt;"><b>Remarks - Customer is not liabile to pay GST under Reverse Charge since" M/s. Mahindra Logistics Ltd." being GTA supplier has opted to pay GST under Forward Charge.</b></u><br/> <br/>
    <b>Terms and Conditions :</b><br/>
    <p style="font-size: 7.5pt;" ><b>
      1.All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
      2.No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
      3.Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.<br/>
      <span style="font-size: 7.5pt;">For Mahindra Logistics  Ltd.</span></b><br/>
    </p><br/><br/>
    <p style="font-size: 9pt;"><br/><br/><br/>
          &nbsp;(Authorised Signatory)<br/><br/>
          <b>Head Office address : </b>1A &amp; 1B, 4th Floor, Techniplex 1, Goregaon (W), Mumbai - 400062, Maharashtra.<br/>
          <b>Regd office address : </b>Mahindra Logistics Ltd, Mahindra Towers, P.K.Kurne Chowk, Worli, Mumbai-400018, Maharashtra.<br/>
    </p>
  </td></tr>
  </table>
</xsl:template>

<xsl:template match="*" mode="second-page-head" >
  <table class="visible_table" style="width:180%;"><!-- Updated 180 from 200 for bulk process -->
    <tr style="font-size: 9pt;">
      <td style="text-align: center; width:2.3%;  word-break: break-all;"><b>Sr. No</b></td>
      <td style="text-align: center; width:4.5%;  word-break: break-all;"><b>Lr No.</b></td>
      <td style="text-align: center; width:5.5%;  word-break: break-all;"><b>LR Date</b></td>
      <td style="text-align: center; width:4.5%;  word-break: break-all;"><b>From</b></td>
      <td style="text-align: center; width:4.5%;  word-break: break-all;"><b>To</b></td>
      <td style="text-align: center; width:5.5%;  word-break: break-all;"><b>Unloading Date</b></td>
      <td style="text-align: center; width:7.5%;  word-break: break-all;"><b>Vendor Invoice No.</b></td>
      <td style="text-align: center; width:6.2%;  word-break: break-all;"><b>Vehicle No.</b></td>
      <td style="text-align: center; width:4.4%;  word-break: break-all;"><b>Trip ID No.</b></td>
      <td style="text-align: center; width:3.3%;  word-break: break-all;"><b>QTY</b></td>
      <td style="text-align: center; width:3.7%;  word-break: break-all;"><b>Total Weight</b></td>
      <td style="text-align: center; width:9.5%;  word-break: break-all;"><b>Vehicle Type</b></td>
      <td style="text-align: center; width:5%;  word-break: break-all;"><b> Freight (Rs.)</b></td>
      <td style="text-align: center; width:5%;  word-break: break-all;"><b>Loading Charges</b></td>
      <td style="text-align: center; width:5.75%;  word-break: break-all;"><b>Unloading Charges</b></td>
      <td style="text-align: center; width:5.45%;  word-break: break-all;"><b>Detention Charges </b></td>
      <td style="text-align: center; width:4.8%;  word-break: break-all;"><b>Sub Total</b></td>
      <td style="text-align: center; width:3.85%;  word-break: break-all;"><b>CGST<br/>&#160; <xsl:value-of select='cgst-percentage'/>%</b></td>
      <td style="text-align: center; width:3.85%;  word-break: break-all;"><b>SGST<br/>&#160; <xsl:value-of select='sgst-percentage'/>%</b></td>
      <td style="text-align: center; width:5.2%;  word-break: break-all;"><b>Bill Amt</b></td>
    </tr>  
  </table> 
</xsl:template>

<xsl:template match="*" mode="second-page-details" >
    <xsl:param name="pos"/>
    <xsl:variable name="trip-number" select="trip-number"/>
    <xsl:variable name="freight" select="format-number(charges/freight-charge, '#', 'coerce')"/>
    <xsl:variable name="loading" select="format-number(charges/loading-charge, '#', 'coerce')"/>
    <xsl:variable name="unloading" select="format-number(charges/unloading-charge, '#', 'coerce')"/>
    <xsl:variable name="detention" select="format-number(charges/detention-charge, '#', 'coerce')"/>
    <xsl:variable name="cgst" select="format-number(charges/cgst-tax , '#', 'coerce')"/>
    <xsl:variable name="sgst" select="format-number(charges/sgst-tax, '#', 'coerce')"/>
    <xsl:variable name="total" select="total-charge"/>
    <xsl:variable name="sub_total" select="format-number(total-charge - ($cgst + $sgst), '##,##0.00')"/>
    <xsl:variable name="transport-order-count" select="/invoice/transport-orders-count"/>
    <table class="visible_table" style="width:180%;"><!-- Updated 180 from 200 for bulk process -->
    <xsl:for-each select="lrs/lr">
        <tr keep-together.within-page="always" style="font-size: 7.5pt;">
          <td style="width:2.3%;  word-break: break-all;">
            <xsl:choose>
              <xsl:when test="position() = 1">
               <xsl:value-of select='$pos'/>
              </xsl:when>
              <xsl:otherwise>
              </xsl:otherwise>
            </xsl:choose>
          </td>
          <td style="width:4.5%;  word-break: break-all;">
            <xsl:value-of select='number'/>
          </td>
          <td style="width:5.5%;;  word-break: break-all;">
            <xsl:value-of select="created-at" />
          </td>
          <td style="width:4.5%;  word-break: break-all;">
            <xsl:value-of select='consignor-city'/>
          </td>
          <td style="text-align: center; width:4.5%;  word-break: break-all;">
            <xsl:value-of select='consignee-city'/>
          </td>
          <td style="text-align: center; width:5.5%;  word-break: break-all;">
            <xsl:value-of select='delivered-at'/></td>
          <td style="text-align: center; width:7.5%; word-break: break-all;">
            <xsl:value-of select='product-invoice-number'/>
          </td>
          <td style="width:6.2%;  word-break: break-all;">
            <xsl:value-of select='vehicle-number'/>
          </td>
          <td style="width:4.4%;">
            <xsl:value-of select='$trip-number'/>
          </td>
          <td style="text-align: right; width:3.3%;  word-break: break-all;">
            <xsl:value-of select='number-of-packages'/>
          </td>
          <td style="text-align: right; width:3.7%;  word-break: break-all;">
            <xsl:value-of select="format-number(weight-in-kgs, '#0')"/>
          </td>
          <td style="width:9.5%;  word-break: break-all;">
            <xsl:value-of select="truck-type"/>
          </td>
          <td style="width:5%;  word-break: break-all;">
            <xsl:if test="position() = 1"> <xsl:value-of select='$freight'/></xsl:if> 
          </td>
          <td style="width:5%;  word-break: break-all;">
             <xsl:if test="position() = 1"><xsl:value-of select='$loading'/></xsl:if>
          </td>
          <td style="width:5.75%;  word-break: break-all;">
             <xsl:if test="position() = 1"><xsl:value-of select='$unloading'/></xsl:if>
          </td>
          <td style="width:5.45%;  word-break: break-all;">
             <xsl:if test="position() = 1"><xsl:value-of select='$detention'/></xsl:if>
          </td>
          <td style="width:4.8%;  word-break: break-all;">
             <xsl:if test="position() = 1"><xsl:value-of select='$sub_total'/></xsl:if>
          </td>
          <td style="width:3.85%;  word-break: break-all;">
              <xsl:if test="position() = 1"> <xsl:value-of select='$cgst'/></xsl:if>
          </td>
          <td style="width:3.85%;  word-break: break-all;">
               <xsl:if test="position() = 1"><xsl:value-of select='$sgst'/></xsl:if>
          </td>
          <td style="width:5.2%;  word-break: break-all;">
               <xsl:if test="position() = 1"><xsl:value-of select='$total'/></xsl:if>
          </td>
        </tr>

      </xsl:for-each>
      <xsl:if test="not(lrs)" >
        <tr keep-together.within-page="always" style="font-size: 7.5pt;">
          <td style="width:2.3%;  word-break: break-all;">
            <xsl:choose>
              <xsl:when test="position() = 1">
               <xsl:value-of select='$pos'/>
              </xsl:when>
              <xsl:otherwise>
              </xsl:otherwise>
            </xsl:choose>
          </td>
          <td style="width:4.5%;  word-break: break-all;">
            <xsl:value-of select='number'/>
          </td>
          <td style="width:5.5%;;  word-break: break-all;">
            <xsl:value-of select='created-at'/>
          </td>
          <td style="width:4.5%;  word-break: break-all;">
            <xsl:value-of select='consignor-city'/>
          </td>
          <td style="text-align: center; width:4.5%;  word-break: break-all;">
            <xsl:value-of select='consignee-city'/>
          </td>
          <td style="text-align: center; width:5.5%;  word-break: break-all;">
            <xsl:value-of select='delivered-at'/>
          </td>
          <td style="text-align: center; width:7.5%; word-break: break-all;">
            <xsl:value-of select='product-invoice-number'/>
          </td>
          <td style="width:6.2%;  word-break: break-all;">
            <xsl:value-of select='vehicle-number'/>
          </td>
          <td style="width:4.4%;">
            <xsl:value-of select='$trip-number'/>
          </td>
          <td style="text-align: right; width:3.3%;  word-break: break-all;">
            <xsl:value-of select='number-of-packages'/>
          </td>
          <td style="text-align: right; width:3.7%;  word-break: break-all;">
            <xsl:value-of select="format-number(weight-in-kgs, '#0')"/>
          </td>
          <td style="width:9.5%;  word-break: break-all;">
            <xsl:value-of select='truck-type'/>
          </td>
          <td style="width:5%;  word-break: break-all;">
            <xsl:value-of select='$freight'/>
          </td>
          <td style="width:5%;  word-break: break-all;">
            <xsl:value-of select='$loading'/>
          </td>
          <td style="width:5.75%;  word-break: break-all;">
            <xsl:value-of select='$unloading'/>
          </td>
          <td style="width:5.45%;  word-break: break-all;">
            <xsl:value-of select='$detention'/>
          </td>
          <td style="width:4.8%;  word-break: break-all;">
            <xsl:value-of select='$sub_total'/>
          </td>
          <td style="width:3.85%;  word-break: break-all;">
              <xsl:value-of select='$cgst'/>
          </td>
          <td style="width:3.85%;  word-break: break-all;">
              <xsl:value-of select='$sgst'/>
          </td>
          <td style="width:5.2%;  word-break: break-all;">
              <xsl:value-of select='$total'/>
          </td>
        </tr>
      </xsl:if>
      </table>
      <xsl:choose>
        <xsl:when test="$pos &lt; 7">
          <xsl:if test= "$pos mod 4 = 0 and not($pos = $transport-order-count)">
            <p style="page-break-before: always;" />
            <xsl:apply-templates mode="second-page-head" select="."/>
          </xsl:if>
        </xsl:when>
        <xsl:otherwise>
          <xsl:if test="$pos mod 10 = 0 and not($pos = $transport-order-count)">
            <p style="page-break-before: always;" />
            <xsl:apply-templates mode="second-page-head" select="."/>
          </xsl:if>
        </xsl:otherwise>
      </xsl:choose>
  </xsl:template>
</xsl:stylesheet>

