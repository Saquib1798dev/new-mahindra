<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:msxsl="urn:schemas-microsoft-com:xslt" xmlns:ext="http://exslt.org/common">
  <xsl:output method="html"/>

  <xsl:variable name="totalpagesize">
    <xsl:value-of select="count(invoice/transport-orders/transport-order)" />
  </xsl:variable>

  <xsl:template match="/invoice">
    <xsl:apply-templates mode="first-page" select="."/>
    <!--<hr style="border-top: dotted 1px;"/>-->
    <!--<p style="page-break-before: always"/>-->
    <!--<hr style="border-top: dotted 1px;"/>-->
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <!--<xsl:variable name="total-charges" select="sum(transport-orders/transport-order/total-charge)"/>-->
    <xsl:variable name="total-charges" select="(*/../total-charge)"/>
    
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

      <table class="visible_table" style="width:175%">
        <xsl:apply-templates mode="second-page-details" select=".">
          <xsl:with-param name="pos" select="position()"/>
        </xsl:apply-templates>
        <xsl:if test= "position() = last()">
          <tr style="font-size:9px;"><td colspan = "16" style="text-align:right;"><b>Total</b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/></b></td>
            <!--<td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges - $total-freight-charges, "##,##0.00")'/></b></td>
            <td style="text-align:right;"><b><xsl:value-of select='format-number($total-charges, "##,##0.00")'/></b></td>-->
          </tr>
        </xsl:if>
      </table>
      <xsl:if test="not(challan-consignee-city = following-sibling::transport-order[1]/challan-consignee-city) or (position() mod 15 = 0)">
        <!--==================-->
        <!--<p style="text-align: right; width: 175%">
          Page <xsl:value-of select="ceiling(position())"/> of <xsl:value-of select="ceiling($totalpagesize)"/>
        </p>-->
        <xsl:if test= "position() = last()">
          <p style="text-align: right">---- END ----</p>
        </xsl:if>
        <!--==================-->
        <p style="page-break-before: always"/>
        <xsl:if test= "position() != last()">
          <xsl:apply-templates mode="second-page-heading" select="."/>
        </xsl:if>
      </xsl:if>
    </xsl:for-each>

    <style>

      <!--@media print{@page {size: landscape;}}
      .first
      {
      width: 110%;
      -webkit-transform: rotate(-90deg);
      -moz-transform:rotate(-90deg);
      filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);

      padding: 0px 0px 0px 45px;
      --><!--border: solid 1px #000;--><!--
      margin-left: 100px;
      margin-bottom: -180px;
      margin-top: -180px;
      --><!--margin-top: -200px;--><!--
      }-->

      @media print{@page {size: landscape}}
      .first
      { width: 100%;
      height: 820px;
      padding: 70px 0px 0px 100px;
      <!--border: solid 1px #000;-->
      -webkit-transform: rotate(-90deg);
      -moz-transform:rotate(-90deg);
      filter:progid:DXImageTransform.Microsoft.BasicImage(rotation=3);
      }

    </style>
  </xsl:template>

  <xsl:template match="*" mode="first-page" >
    <xsl:variable name="total-freight-charges" select="sum(transport-orders/transport-order/charges/freight-charge)"/>
    <div class="first">
      <table class="invisible_table" style="width:170%">
      <tr>
        <td style="width:20%; float: left">
          <center>
            <img src = "{logo}" width="200px" height="75px"></img>
          </center>
        </td>
        <td style="vertical-align: bottom; font-size: 20px;">
          
        </td>
        <td style="width:22%;">
          <span style="text-align: justify;-moz-text-align-last: center;text-align-last: center;">
            <xsl:value-of select="vendor-address-code"/><br />
            <xsl:value-of select="vendor-address-line1"/>&#160;
            <xsl:value-of select="vendor-address-line2"/>&#160;
            <xsl:value-of select="vendor-address-line3"/>&#160;
            <xsl:value-of select="vendor-city-name"/>&#160;
            <xsl:value-of select="vendor-pin"/>
          </span>
        </td>
        <td style="vertical-align: middle; width:40%;">
        </td>
      </tr>
      <tr>
        <td colspan="4">
          <hr style="border-top:"/>
        </td>
      </tr>
      <tr>
        <td style="width:20%; float: left">
          
        </td>
        <td style="vertical-align: bottom; font-size: 20px;">
          <center>
            <b>
              INVOICE
            </b>
          </center>
        </td>
        <td style="width:22%;">
          
        </td>
        <td style="vertical-align: middle; width:40%;">
        </td>
      </tr>
    </table>
    <div class="primary" style="width: 100mm;">
      <table class="invisible_table">
        <!--<tr><td>To,</td></tr>-->
        <tr><td><u><xsl:value-of select="customer-name"/></u></td></tr>
        <tr><td><u><xsl:value-of select="customer-address-line1"/></u></td></tr>
        <tr><td><u><xsl:value-of select="customer-address-line2"/></u></td></tr>
        <tr><td><u><xsl:value-of select="customer-city-name"/>  <xsl:value-of select="customer-pin"/></u></td></tr>
      </table>
    </div>
    <!--<div class="clear"></div>-->
    <div class="primary">
        <table class="invisible_table">
          <tr>
            <td>
              <b>Customer PAN No :</b>
            </td>
            <td>
              <xsl:value-of select='customer-tin'/>
            </td>
          </tr>
          <tr>
            <td>
              <b>Customer Service Tax No :</b>
            </td>
            <td>
              <xsl:value-of select='customer-st-number'/>
            </td>
          </tr>
        </table>
      </div>
      <div class="clear"></div>
    <table class="invisible_table">
      <tr><td colspan="3"></td></tr>
      <tr>
        <td><xsl:value-of select='additional-notes-1'/></td>
        <td><xsl:value-of select='additional-notes-2'/></td>
        <td><xsl:value-of select='additional-notes-3'/></td>
      </tr>
    </table>
    <div class="clear"></div>
    <hr style="border-top:"/>
    <div class="primary" style="width:75mm !important;">
        <table class="invisible_table">
          <tr>
            <td>
              <b>Invoice # : </b>
            </td>
            <xsl:choose>
              <xsl:when test="number != ''">
                <td>
                  <xsl:value-of select='number'/>
                </td>
              </xsl:when>
              <xsl:otherwise>
                <td>
                  <xsl:value-of select='id'/>
                </td>
              </xsl:otherwise>
            </xsl:choose>
          </tr>
          <tr>
            <td>
              <b>Invoice Date :</b>
            </td>
            <td>
              <xsl:value-of select='invoice-date'/>
            </td>
          </tr>
        </table>
      </div>
      <div class="secondary" style="width:94mm !important;">
        <table class="invisible_table">
          <tr>
            <td>
              <b>PAN No :</b>
            </td>
            <td>
              <xsl:value-of select='tin'/>
            </td>
          </tr>
          <tr>
            <td>
              <b>Service Tax No :</b>
            </td>
            <td>
              <xsl:value-of select='st-number'/>
            </td>
          </tr>
          <tr>
            <td>
              <b>CIN No :</b>
            </td>
            <td>
              <xsl:value-of select='cst-number'/>
            </td>
          </tr>
          <tr>
            <td>
              <b>Nature of Services :</b>
            </td>
            <td>
              <b>Transportation of Goods by Road</b>
            </td>
          </tr>
        </table>
      </div>
      <div class="clear"></div>
      <table class="visible_table">
        <tr>
          <td>
            <center>SR. No.</center>
          </td>
          <td style="width:70%;">
            <center>Description</center>
          </td>
          <td>
            <center>Rate</center>
          </td>
          <td>
            <center>Total Amount</center>
          </td>
        </tr>
        <xsl:for-each select="charges">
          <xsl:for-each select="*">
            <tr>
              <td>
                <xsl:value-of select='position()'/>
              </td>
              <td>
                <b>
                  <xsl:value-of select='display-name'/>
                </b>
              </td>
              <td style="text-align:right;">
                <xsl:if test="is-tax-line = 'true'">
                  <xsl:choose>
                    <xsl:when test= "display-name = 'Service Tax'">
                      <xsl:value-of select='../../transport-orders/transport-order/tax-rate'/>%
                    </xsl:when>
                    <xsl:when test= "display-name = ../../transport-orders/transport-order/charges-cess1-rate/name">
                      <xsl:value-of select='../../transport-orders/transport-order/charges-cess1-rate/rate'/>%
                    </xsl:when>
                    <xsl:when test= "display-name = ../../transport-orders/transport-order/charges-cess2-rate/name">
                      <xsl:value-of select='../../transport-orders/transport-order/charges-cess2-rate/rate'/>%
                    </xsl:when>
                  </xsl:choose>
                </xsl:if>
              </td>
              <td style="text-align:right;">
                <xsl:value-of select='format-number(amount, "##,##0.00")'/>
              </td>
            </tr>
          </xsl:for-each>
        </xsl:for-each>
        <tr>
          <td></td>
          <td>
            <b>Total</b>
          </td>
          <td></td>
          <td style="text-align:right;">
            <strong>
              <xsl:value-of select='format-number(*/../total-charge, "##,##0.00")'/>
            </strong>
          </td>
        </tr>
        <xsl:if test="../show-advance-paid = 'true'">
          <tr>
            <td></td>
            <td>
              <strong>Advance Paid</strong>
            </td>
            <td></td>
            <td class="amount" style="text-align:right;">
              <strong>
                <xsl:value-of select='format-number(../total-advance-paid, "##,##0.00")'/>
              </strong>
            </td>
          </tr>
          <tr>
            <td></td>
            <td>
              <strong>Balance Payable</strong>
            </td>
            <td></td>
            <td class="amount" style="text-align:right;">
              <strong>
                <xsl:value-of select='format-number(../total-balance-payable, "##,##0.00")'/>
              </strong>
            </td>
          </tr>
        </xsl:if>
      </table>
      <br/>
      <b>Rupees : </b><u>
        <xsl:value-of select='total-charge-in-words'/>
      </u><br/><br/>
      <b>Terms and Conditions :</b><br/>
      <p style="font-size: 7.4pt;">
        1. All Payments by cheques / drafts in favor of "<xsl:value-of select="vendor-name"/>” should be crossed to payees account.<br/>
        2. No Claims and / or discrepancy if any shall be considered unless brought to the notice of the company in writing within 3 days of the receipt of the bill.<br/>
        3. Dispute if any shall be subjected to the jurisdiction of Mumbai Courts only.<br/>
        4. This being a GTA service, the relevant Service Tax is to be paid by the Consignor/Consignee directly into the Government Treasury.<br/>
        5. We declare, CENVAT credit on inputs, capital goods and input services, used for providing the taxable service, has not been taken under the provisions of the CENVAT Credit Rules, 2004.
      </p><br/><br/>
      For <b>
        <xsl:value-of select="vendor-name"/>.
      </b><br/><br/><br/><br/><br/><br/><br/>
      (Authorised Signatory)<br/><br/>
      <p style="font-size: 9pt;">
        <b>Head Office address : </b><xsl:value-of select="service-provider-address-text"/><br/>
        <b>Regd office address : </b>Mahindra Logistics  Ltd, Mahindra  Towers, P.K.Kurne Chowk, Worli, Mumbai-400018.
      </p>
      <!--<p style="text-align: right;">
        Page <xsl:value-of select="1"/> of <xsl:value-of select="ceiling($totalpagesize)"/>
      </p>-->
      <!--<p style="font-size: 9pt;">-->
        <xsl:variable name="TotalAbatement" select="($total-freight-charges * 0.70)"/>
        <xsl:variable name="TotalFreight" select="($total-freight-charges * 0.30)"/>
        <xsl:variable name="ServiceTax" select="($total-freight-charges * 0.30 * 0.14)"/>
        <xsl:variable name="Cess" select="($total-freight-charges * 0.30 * 0.005)"/>

        <table class="invisible_table" style="font-size: 11px; ">
        <tr>
          <td style="width: 60%;"></td>
          <td>
            <table>
              <tr>
                <td>
                  <strong>Service Tax Calculation</strong>
                </td>
                <td></td>
              </tr>
              <tr>
                <td>Amount of Taxable Service Provided</td>
                <td style="text-align: right">
                  <xsl:value-of select='format-number($total-freight-charges, "##,##0.00")'/>
                </td>
              </tr>
              <tr>
                <td>Less: Abatement 70%</td>
                <td style="text-align: right">
                  <xsl:value-of select='format-number($TotalAbatement, "##,##0.00")'/>
                </td>
              </tr>
              <tr>
                <td>Taxable Amount @ 30% of Freight</td>
                <td style="text-align: right">
                  <xsl:value-of select='format-number($TotalFreight, "##,##0.00")'/>
                </td>
              </tr>
              <tr>
                <td>Service Tax @ 14%</td>
                <td style="text-align: right">
                  <xsl:value-of select='format-number($ServiceTax, "##,##0.00")'/>
                </td>
              </tr>
              <tr>
                <td>Swachh Bharat Cess @ 0.5%</td>
                <td style="text-align: right">
                  <xsl:value-of select='format-number($Cess, "##,##0.00")'/>
                </td>
              </tr>
              <tr>
                <td>Krishi Kalyan Cess @ 0.5%</td>
                <td style="text-align: right">
                  <xsl:value-of select='format-number($Cess, "##,##0.00")'/>
                </td>
              </tr>
              <tr>
                <td>
                  <strong>Total Service tax liability</strong>
                </td>
                <td style="text-align: right">
                  <xsl:variable name="TotalServiceTaxPayable" select='format-number($ServiceTax + $Cess + $Cess, "##,##0.00")'/>
                  <xsl:value-of select="$TotalServiceTaxPayable"/>
                </td>
              </tr>
            </table>
          </td>
        </tr>
      </table>
      <!--</p>-->
      <div class="clear"></div>
    </div>
  </xsl:template>

  <xsl:variable name="invoiceid">
    <xsl:value-of select="invoice/id" />
  </xsl:variable>

  <xsl:variable name="invoicedate">
    <xsl:value-of select="invoice/invoice-date" />
  </xsl:variable>

  <xsl:variable name="transportorderscount">
    <xsl:value-of select="invoice/transport-orders-count" />
  </xsl:variable>

  <xsl:template match="*" mode="second-page-heading" >
    <table class="invisible_table" style="width:175%">
      <tr>
        <td style="vertical-align: top;width:100%;">
          <center>
            <b>ANNEXURE</b>
          </center>
        </td>
      </tr>
    </table>
    <table class="invisible_table" style="width:176%;">
      <tr>
        <td style="width:80px;">
          <b>Invoice # : </b>
        </td>
        <td style="width:250px;">
          <xsl:value-of select='$invoiceid'/>
        </td>
        <!--<xsl:choose>
          <xsl:when test="number != ''">
            <td>
              <xsl:value-of select='number'/>
            </td>
          </xsl:when>
          <xsl:otherwise>
            <td>
              <xsl:value-of select='id'/>
            </td>
          </xsl:otherwise>
        </xsl:choose>-->
        <td style="width:60%;"></td>
        <td style="width:120px;">
          <b>Invoice Date :</b>
        </td>
        <td style="width:100px;">
          <!--<xsl:value-of select='invoice-date'/>-->
          <xsl:value-of select='$invoicedate'/>
        </td>
      </tr>
    </table>
    <br/>
    <table class="visible_table" style="width:175%">
      <tr style="font-size:9.5px;">
        <td style="width:15px">
          <b>Sr. No</b>
        </td>
        <td style="width:60px">
          <b>JSW Invoice No</b>
        </td>
        <td style="width:50px">
          <b>JSW Inv Date</b>
        </td>
        <td style="width:60px">
          <b>Billing Doc No</b>
        </td>
        <td style="width:45px">
          <b>Trip Number</b>
        </td>
        <td style="width:50px">
          <b>Lr#/VHC#</b>
        </td>
        <td style="width:50px">
          <b>Delivery Date</b>
        </td>
        <td style="width:60px">
          <b>Vehicle Number</b>
        </td>
        <td style="width:50px">
          <b>Vehicle Type</b>
        </td>
        <!--<td style="width:20px">
          <b>PCS</b>
        </td>-->
        <td style="width:50px">
          <b>From</b>
        </td>
        <td style="width:50px">
          <b>To</b>
        </td>
        <td style="width:65px">
          <b>Consignee</b>
        </td>
        <td style="width:65px">
          <b>Products</b>
        </td>
        <td style="width:40px">
          <b>Weight (Tonnes)</b>
        </td>
        <td style="width:40px">
          <b>Billable Weight (Tonnes)</b>
        </td>
        <td style="width:40px">
          <b>Per Ton Rate</b>
        </td>
        <!--<td style="width:40px">
          <b>Delivery Date</b>
        </td>-->
        <td style="width:50px">
          <b>Total Freight Charges</b>
        </td>
        <!--<td style="width:40px">
          <b>Other Charges</b>
        </td>
        <td style="width:50px">
          <b>Total Charges</b>
        </td>-->
      </tr>
    </table>
  </xsl:template>

  <xsl:template match="*" mode="second-page-details" >
    <xsl:param name="pos"/>
    <xsl:variable name="freight-charge" select="translate(number(charges/freight-charge), 'aN', '0')"/>
    <xsl:variable name="total-charge" select="translate(number(total-charge), 'aN', '0')"/>
    <!--<xsl:variable name="billable-weight" select="volumetric-weight-in-tonnes"/>-->
    <tr style="font-size:9.5px;">
      <td style="width:15px">
        <xsl:value-of select="$pos"/>
      </td>
      <td style="width:60px">
        <xsl:value-of select='product-invoice-number'/>
      </td>
      <td style="width:50px">
        <xsl:if test= "type != 'TripOrder'">
          <!--<xsl:variable name="Date" select="created-at"/>
          <xsl:value-of select="substring($Date,9,2)" /><xsl:value-of select="substring($Date,5,3)" />-<xsl:value-of select="substring($Date,0,5)" />-->
          <!--<xsl:value-of select="created-at" />-->
          <xsl:value-of select="ready-for-pickup-at" />
        </xsl:if>
      </td>
      <td style="width:60px">
        <xsl:value-of select='ref2'/>
      </td>
      <td style="width:45px">
        <xsl:choose>
          <xsl:when test="type = 'AttachedVehicleOrder'">
            <xsl:choose>
              <xsl:when test="number != ''">
                <xsl:value-of select='number'/>
              </xsl:when>
              <xsl:otherwise>
                <xsl:value-of select='id'/>
              </xsl:otherwise>
            </xsl:choose>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='trip-number'/>
          </xsl:otherwise>
        </xsl:choose>
      </td>
      <td style="width:50px">
        <xsl:if test= "type != 'TripOrder' and type != 'AttachedVehicleOrder'">
          <xsl:value-of select='number'/>
        </xsl:if>
      </td>
      <td style="width:50px">
        <!--<xsl:variable name="Date" select="delivered-at"/>
        <xsl:value-of select="substring($Date,9,2)" /><xsl:value-of select="substring($Date,5,3)" />-<xsl:value-of select="substring($Date,0,5)" />-->
        <xsl:value-of select="delivered-at" />
      </td>
      <td style="width:60px">
        <xsl:value-of select='vehicle-number'/>
      </td>
      <td style="width:50px">
        <xsl:value-of select='truck-type'/>
      </td>
      <!--<td style="width:20px">
        <xsl:choose>
          <xsl:when test= "type = 'TripOrder'">
            <xsl:value-of select='sum(lrs/lr/number-of-packages)'/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select='number-of-packages'/>
          </xsl:otherwise>
        </xsl:choose>
      </td>-->
      <td style="width:50px">
        <xsl:value-of select='consignor-city'/>
      </td>
      <td style="width:50px">
        <xsl:value-of select='consignee-city'/>
      </td>
      <td style="width:65px">
        <font style="font-size: 8.5px;">
          <xsl:value-of select='consignee-company-name'/>
        </font>
      </td>
      <td style="width:65px">
        <font style="font-size: 8.5px;">
          <xsl:value-of select="substring-before(product-name,':')" />
        </font>
      </td>
      <td style="text-align: right; width:40px">
        <xsl:value-of select="format-number(weight-in-tonnes, '#0.00')"/>
      </td>
      <td style="text-align: right; width:40px">
          <!--<xsl:choose>
            <xsl:when test="rating-rule-freight-charge = 0">
              <xsl:value-of select="translate(number(format-number(rating-rule-higher-unit-limit, '#0.00')), 'aN', '0')"/>
            </xsl:when>
            <xsl:otherwise>

              <xsl:choose>
                <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                  <xsl:value-of select="translate(number(format-number($freight-charge div rating-rule-freight-charge, '#0.00')), 'aN', '0')"/>
                </xsl:when>
                <xsl:otherwise>
                  <xsl:value-of select="translate(number(format-number(rating-rule-min-charge div rating-rule-freight-charge, '#0.00')), 'aN', '0')"/>
                </xsl:otherwise>
              </xsl:choose>

            </xsl:otherwise>
          </xsl:choose>-->

        <xsl:choose>
          <xsl:when test="rating-rule-freight-charge = 0">
            <xsl:variable name="billable-weight" select="rating-rule-higher-unit-limit"/>
            <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
          </xsl:when>
          <xsl:otherwise>

            <xsl:choose>
              <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                <xsl:variable name="billable-weight" select="$freight-charge div rating-rule-freight-charge"/>
                <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
              </xsl:when>
              <xsl:otherwise>
                <xsl:variable name="billable-weight" select="rating-rule-min-charge div rating-rule-freight-charge"/>
                <xsl:value-of select="translate(number(format-number($billable-weight, '#0.00')), 'aN', '0')"/>
              </xsl:otherwise>
            </xsl:choose>

          </xsl:otherwise>
        </xsl:choose>
        
      </td>
      <td style="text-align: right; width:40px;">
        <xsl:choose>
          <xsl:when test="rating-rule-freight-charge = 0">
            <xsl:variable name="billable-weight" select="rating-rule-higher-unit-limit"/>
            <xsl:value-of select="translate(number(format-number($freight-charge div $billable-weight, '#0.00')), 'aN', '0')"/>
          </xsl:when>
          <xsl:otherwise>

            <xsl:choose>
              <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                <xsl:variable name="billable-weight" select="$freight-charge div rating-rule-freight-charge"/>
                <xsl:value-of select="translate(number(format-number($freight-charge div $billable-weight, '#0.00')), 'aN', '0')"/>
              </xsl:when>
              <xsl:otherwise>
                <xsl:variable name="billable-weight" select="rating-rule-min-charge div rating-rule-freight-charge"/>
                <xsl:value-of select="translate(number(format-number($freight-charge div $billable-weight, '#0.00')), 'aN', '0')"/>
              </xsl:otherwise>
            </xsl:choose>

          </xsl:otherwise>
        </xsl:choose>
        
        <!--<xsl:choose>
          <xsl:when test="volumetric-weight-in-tonnes &gt; 0">
            <xsl:value-of select="translate(number(format-number($freight-charge div volumetric-weight-in-tonnes, '#0.00')), 'aN', '0')"/>
          </xsl:when>
          <xsl:otherwise>

            <xsl:choose>
              <xsl:when test="rating-rule-freight-charge = 0">
                <xsl:value-of select="translate(number(format-number($freight-charge div rating-rule-higher-unit-limit, '#0.00')), 'aN', '0')"/>
              </xsl:when>
              <xsl:otherwise>

                <xsl:choose>
                  <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                    <xsl:value-of select="translate(number(format-number($freight-charge div ($freight-charge div rating-rule-freight-charge), '#0.00')), 'aN', '0')"/>
                  </xsl:when>
                  <xsl:otherwise>
                    <xsl:value-of select="translate(number(format-number($freight-charge div (rating-rule-min-charge div rating-rule-freight-charge), '#0.00')), 'aN', '0')"/>
                  </xsl:otherwise>
                </xsl:choose>

              </xsl:otherwise>
            </xsl:choose>

          </xsl:otherwise>
        </xsl:choose>-->

      </td>
      <!--<td style="width:40px">
        <xsl:variable name="Date" select="delivered-at"/>
        <xsl:value-of select="substring($Date,9,2)" /><xsl:value-of select="substring($Date,5,3)" />-<xsl:value-of select="substring($Date,0,5)" />
      </td>-->
      <td style="text-align: right; width:50px;">
        <xsl:value-of select="format-number($freight-charge, '#0.00')"/>
      </td>
      <!--<td style="text-align: right; width:40px;">
        <xsl:value-of select="format-number($total-charge - $freight-charge, '#0.00')"/>
      </td>
      <td style="text-align: right; width:50px;">
        <xsl:value-of select="format-number($total-charge, '#0.00')"/>
      </td>-->
    </tr>
    <xsl:if test= "type = 'TripOrder'">
      <xsl:for-each select="lrs/lr">
        <tr style="font-size:9.5px;">
          <td style="width:15px"></td>
          <td style="width:60px">
            <xsl:value-of select='product-invoice-number'/>
          </td>
          <td style="width:50px">
            <!--<xsl:variable name="Date" select="created-at"/>
            <xsl:value-of select="substring($Date,9,2)" /><xsl:value-of select="substring($Date,5,3)" />-<xsl:value-of select="substring($Date,0,5)" />-->
            <xsl:value-of select="created-at" />
          </td>
          <td style="width:60px">
            <xsl:value-of select='ref2'/>
          </td>
          <td style="width:45px"></td>
          <td style="width:50px">
            <xsl:value-of select='number'/>
          </td>
          <td style="text-align: center; width:50px;">----</td>
          <td style="width:60px">
            <xsl:value-of select='vehicle-number'/>
          </td>
          <td style="width:50px">
            <xsl:value-of select='truck-type'/>
          </td>
          <!--<td style="width:20px">
            <xsl:value-of select='number-of-packages'/>
          </td>-->
          <td style="width:50px">
            <xsl:value-of select='consignor-city'/>
          </td>
          <td style="width:50px">
            <xsl:value-of select='consignee-city'/>
          </td>
          <td style="width:65px">
            <font style="font-size: 8.5px;">
              <xsl:value-of select='consignee-company-name'/>
            </font>
          </td>
          <td style="width:65px">
            <font style="font-size: 8.5px;">
              <xsl:value-of select="substring-before(product-name,':')" />
            </font>
          </td>
          <td style="text-align: right; width:40px">
            <xsl:value-of select="format-number(weight-in-tonnes, '#0.00')"/>
          </td>
          <td style="text-align: right; width:40px">

            <xsl:choose>
              <xsl:when test="rating-rule-freight-charge = 0">
                <xsl:value-of select="translate(number(format-number(rating-rule-higher-unit-limit, '#0.00')), 'aN', '0')"/>
              </xsl:when>
              <xsl:otherwise>

                <xsl:choose>
                  <xsl:when test="$freight-charge &gt; rating-rule-min-charge">
                    <xsl:value-of select="translate(number(format-number($freight-charge div rating-rule-freight-charge, '#0.00')), 'aN', '0')"/>
                  </xsl:when>
                  <xsl:otherwise>
                    <xsl:value-of select="translate(number(format-number(rating-rule-min-charge div rating-rule-freight-charge, '#0.00')), 'aN', '0')"/>
                  </xsl:otherwise>
                </xsl:choose>

              </xsl:otherwise>
            </xsl:choose>
                        
          </td>
          <td style="text-align: center; width:40px;">----</td>
          <td style="text-align: center; width:50px;">----</td>
          <!--<td style="text-align: center; width:40px;">----</td>
          <td style="text-align: center; width:50px;">-----</td>-->
        </tr>
      </xsl:for-each>
    </xsl:if>

  </xsl:template>

</xsl:stylesheet>
