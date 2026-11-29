# Massachusetts CSI Data Analysis


# Data Analysis

## Original Data Files

First, I accessed a few different publicly available data files from the
[Massachusetts Department of Elementary and Secondary Education
(DSES)](https://www.doe.mass.edu/accountability/lists-tools/default.html).
The data files used are: \* 2026 Accountability Determinations for
Districts and Schools \* 2026 Accountability Research File: Percentile
Calculations \* 2025 Accountability Research File: Percentile
Calculations \* Federal Designations 2025

I have also requested the Federal Designations files from 2023 and 2024
to get a longer timeline view, since those are no longer on the public
website.

## Combining Data

I used Claude AI to cross reference and combine the data files into a
single CSV file with all of the necessary data for a regression
discontinuity design.

In doing so, I chose to narrow the scope to just elementary schools
since that is the focus of my dissertation. High schools can be
identified for CSI designation based on graduation rate and cohort
criteria, not just academic outcome criteria, so removing those from the
data set also removed some fuzziness that otherwise may have existed.
CSI criteria also already narrows the scope to only schools designated
as receiving Title I funding.

The single combined CSV used the following columns from each of the
above files:

### **File:** 2025 Accountability Research File: Percentile Calculations, “NonHS” tab, “All Students” rows only

*Note: School type indicates grade level range, e.g. elementary, middle,
or high school.*

| CSV column  | Source column               |     |
|-------------|-----------------------------|-----|
| org         | School Code (A)             |     |
| name        | School Name (C)             |     |
| type_2025   | 2025 School Type (F)        |     |
| index_2025  | 2025 Weighted mean (DA)     |     |
| pctile_2025 | 2025 School percentile (DB) |     |

### **File:** 2026 Accountability Research File: Percentile Calculations, “NonHS” tab, “All Students” rows only

| CSV column  | Source column               |     |
|-------------|-----------------------------|-----|
| index_2026  | 2026 Weighted mean (DA)     |     |
| pctile_2026 | 2026 School percentile (DB) |     |

### **File:** 2026 Accountability Determinations for Districts and Schools, “Table 2 - Schools” tab

*Note: Title I status was used to cross-reference CSI status
requirements and ensure schools selected above the line were appropriate
for comparison.*

| CSV column | Source column                                          |     |
|------------|--------------------------------------------------------|-----|
| district   | District Name                                          |     |
| title1     | Title I Status                                         |     |
| tgt_2025   | 2025 Annual Criterion-Referenced Target Percentage (%) |     |
| tgt_2026   | 2026 Annual Criterion-Referenced Target Percentage (%) |     |

### **File:** Federal Designations 2025, “2025 Federal Designation” tab

*Note: Federal Designations for 2025 were used because the goal is to
look at how having CSI designation in 2025 impacted student achievement
outcomes in 2026.*

| CSV column | Source column |  |
|----|----|----|
| csi_2025 | 2025 Federal Designation (coded 1 if it includes “CSI”, otherwise 0) |  |

## Narrowing the Sample

Once this CSV was created, I had Claude AI go through and ensure that
only schools fitting the analysis were included. This means that it
removed non-Title I schools (since they cannot be designated with CSI
status under the legislation and are therefore not an apt comparison) as
well as non-elementary schools. This did result in a relatively small
sample of only 15 elementary schools designated with CSI status, as
noted later under limitations.

## Running the Regression Discontinuity Design

I am brand new to R and regression discontinuity designs so I relied on
Claude to get me started. It generated code for me, which I uploaded
into Positron, and then I ran it line by line and added comments and
reordered pieces of it as I went, using Claude to learn more about the
syntax and elements of R throughout.

The original Claude R file is in this project as
`csi_rdd_elementary_claude.R`, my final edited version is
`csi_rdd_elementary.R` and everything from the console from the first
learning analysis session is saved as `analysis.txt`

I then went through my R file (the same one as above) and cleaned up my
comments further to my preferences so that I felt I could return to it
another time and read through it with decent understanding.

Finally, I re-ran the analysis from my updated R file. Here is the code
that I ran along with the ouputs:

### Setup

In the first step, I ran the block below to load the two libraries
needed for the analysis, load my dataset, and create two new columns.

    library(rdrobust)
    library(rddensity)

    data <-read.csv("elementary_rdd_2025.csv", colClasses = c(org = "character"))

    data$x <- -data$run
    data$gain <- data$tgt_2026 - data$tgt_2025 

    table(below_cutoff = data$run < 0, csi = data$csi_2025)

I then created a table to check that the cutoff between CSI and non-CSI
designated schools was clean. The table below is an approximation of the
output, given the limitations of Markdown table formatting, where
`csi_0` indicates schools not designated as CSI and `csi_1` is schools
that do have CSI designation.

| below_cutoff | csi_0 | csi_1 |
|--------------|-------|-------|
| FALSE        | 528   | 0     |
| TRUE         | 0     | 15    |

The counts show that there is a clean cutoff, with 15 schools holding
CSI designation.

### Generating Plots

Next, I generated plots for the true cutoff and the placebo version,
which uses the same year academic data as a comparison.

    rdplot(data$tgt_2026, data$x, c = 0, 
           p = 1,
           x.label = "Distance from CSI cutoff (CSI to the right)",
           y.label = "2026 annual target %",
           title = "True Cutoff")
    rdplot(data$tgt_2025, data$x, c = 0, 
           p = 1,
           x.label = "Distance from CSI cutoff (CSI to the right)",
           y.label = "2025 annual target %",
           title = "Placebo")

These plots generated like so:

![true cutoff plot with p set to 1](images/true-cutoff-p1.png) ![placebo
plot with p set to 1](images/placebo-p1.png)

I did try changing the p values, however doing so did not remove or
materially alter the jump at zero. Here is an example with `p = 2` for
the true cutoff plot:

![true cutoff plot with p set to 2](images/true-cutoff-p2.png)

While there is a jump visible in the True Cutoff plot, there is also a
jump visible in the placebo plot.

**Given that we don’t have prior year data about CSI designation, this
is difficult to interpret at this point.**

### Estimates

This is where my knowledge of regression discontinuity designs gets
shaky, to be honest. Here is the code I ran and the outputs:

#### Estimate for the True Cutoff

    summary(rdrobust(data$tgt_2026, data$x, c = 0))

#### Estimate for the Placebo

    summary(rdrobust(data$tgt_2025, data$x, c = 0))

#### Estimate For the Gain

This one is asking about whether CSI schools changed more from 2025 to
2026.

    summary(rdrobust(data$gain, data$x, c = 0))

### Final Checks

The last two pieces are checks about if the results change with
different bandwiths, and a check on the density to see if the placement
of schools on either side of the cutoff was likely manipulated.

#### Bandwidths

The bandwidth check code is different from everything else, in that it
is a loop that runs through the rdrobust function four times, each with
a different bandwidth setting:

    for (h in c(4, 6, 8, 10)) {
      r <- rdrobust(data$tgt_2026, data$x, c = 0, h = h)
      cat("h =", h, " est =", round(r$coef[1], 2),
          " robust p =", round(r$pv[3], 3),
          " N left/right =", r$N_h, "\n")
    }

Here is the output: \| bandwidth \| estimate \| p-value \| N left/ right
\| \| — \| — \| — \| — \| \| 4 \| -6.53 \| 0.688 \| 23/8 \| \| 6 \|
-0.54 \| 0.762 \| 38/10 \| \| 8 \| -0.7 \| 0.912 \| 54/13 \| \| 10 \|
0.08 \| 0.928 \| 64/15 \|

*Note: Bandwidth is the *h* value and only schools within ±h points of
the cutoff value of 0 are included in each estimate. The estimate is the
jump in the cutoff in percentage points, CSI minus non-CSI. N left/
right is the number of non-CSI and CSI schools included inside the
bandwidth.*

This tells me that there is **no evidence of an effect on outcomes from
CSI designation**.

#### Density

The density check code is:

    summary(rddensity(X = data$x, c = 0))

The headline here is that the p-value from the density check is
**0.0402**, which is borderline and could be caused by the small sample
size and/or the exclusion of middle schools from the sample. It might be
worth running this analysis using all K-8 schools.

## Conclusion

Based on the available data, there is no evidence that CSI has an effect
on Massachusetts’ elementary schools academic achievement outcomes as
measured by their accountability system.

## Limitations

One limitation that my decided-upon scope of elementary grades caused
was that it provided a relatively small sample. There are only 15
elementary schools (out of 543 elementary schools designated as Title I)
with CSI designation, however for an exploratory analysis I am willing
to accept this limitation.

An additional limitation is that it is not entirely clear from the
documentation whether the cutoff point is set across all schools
regardless of grade level, or within each grade band. If the cutoff was
set from ranking all non-high schools (inclusive of middle schools) then
this analysis’ density test is going to have some mechanical issues
since it looks only at a subset of those sechools (elementary schools).

Finally, the available public data only allowed me to look from one
year’s designation to the next year’s outcomes, which is a relatively
short turnaround for changes to student achievement. Should the
designations from 2023 and/or 2024 become available, that woudl allow
for a longer-term analysis.
