<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="html"/>

  <!-- Template for manifest -->
  <xsl:template match="manifest">
    <div style="page-break-before: always;">
      <table class="visible_table" border="1" cellspacing="0" cellpadding="5" style="border-collapse:collapse; width:100%;">

        <!-- FORM 19 Header -->
        <tr>
          <td colspan="12" style="text-align:center; font-weight:bold; font-size:18px; border:none;">FORM 19</td>
        </tr>
        <tr>
          <td colspan="12" style="text-align:center; font-weight:bold; border:none;">[Refer Rule 43]</td>
        </tr>
        <tr>
          <td colspan="12" style="text-align:center; font-weight:bold; border:none;">
            REGISTER TO BE MAINTAINED BY HOLDER OF TRADE CERTIFICATE
          </td>
        </tr>

        <!-- Column Headers -->
        <tr>
          <td><b>Source name and address</b></td>
          <td><b>Date</b></td>
          <td><b>Dealer’s name and address</b></td>
          <td><b>Trade certificate number</b></td>
          <td><b>Description of motor vehicle</b></td>
          <td><b>Chassis number of Motor Vehicle</b></td>
          <td><b>Purpose for which vehicle sent out or brought</b></td>
          <td><b>Driver’s name, licence No. and address and whether he is the employee of the holder of trade certificate</b></td>
          <td><b>Hours of leaving premises by the vehicle</b></td>
          <td><b>Hours of return to premises or reaching destination by the vehicle</b></td>
          <td><b>Mileage covered between the hours noted in columns (6) and (7)</b></td>
          <td><b>Signature and designation of the person authorised by the holder</b></td>
        </tr>

        <!-- Column Numbers -->
        <tr>
          <td align="center"></td>
          <td align="center">(1)</td>
          <td align="center">(1A)</td>
          <td align="center">(2)</td>
          <td align="center">(3)</td>
          <td align="center">(3A)</td>
          <td align="center">(4)</td>
          <td align="center">(5)</td>
          <td align="center">(6)</td>
          <td align="center">(7)</td>
          <td align="center">(8)</td>
          <td align="center">(9)</td>
        </tr>

        <!-- Loop through all lrs/lr -->
        <xsl:for-each select="lrs/lr">
          <tr>
            <td><xsl:value-of select="consignor-code"/>- <xsl:value-of select="consignor-comp-name"/>, <xsl:value-of select="consignor-address1"/></td>
            <td><xsl:value-of select="../../manifest-date"/></td>
            <td><xsl:value-of select="consignee-code"/>- <xsl:value-of select="consignee-comp-name"/>, <xsl:value-of select="consignee-address1"/></td>
            <td><xsl:value-of select="../../pickup-vehicle-number"/></td>
            <td><xsl:value-of select="product-name"/>(<xsl:value-of select="product-category"/>)</td>
            <td><xsl:value-of select="lr-inventory-reference"/></td>
            <td>For proceeding to or returning from an exhibition of motor vehicles or any place at which the vehicle is to be or has been offered for sale</td>
            <td><xsl:value-of select="../../driver-name"/>(<xsl:value-of select="../../driver-mobile-number"/>)</td>
            <td><xsl:value-of select="../../manifest-dispatch-date"/></td>
            <td><xsl:value-of select="display-original-eta-with-time"/></td>
            <td><xsl:value-of select="distance-in-kms" /></td>
            <td></td>
          </tr>
        </xsl:for-each>

      </table>
    </div>

    <style>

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

</xsl:stylesheet>
