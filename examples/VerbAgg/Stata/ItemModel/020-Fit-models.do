* =============================================================================
* Stata/ItemModel/020-Fit-models.do
* Fits four ordered logistic models with meologit. Rows are responses, and
* responses from the same person share random effects.
*   m1  item features and person features, with a random intercept
*   m2  m1, and the gap between want and do items varies from person to person
*   m3  m2, and the gap also differs by gender (the final model)
*   m4  m3, with a separate term for each item in place of the item features.
*       It shows how much the item features leave unexplained.
* The ordered model assumes that each odds ratio is the same wherever the 3
* answers are split in 2. Two logistic models check that for m3.
*   s1  Perhaps or Yes, compared with No
*   s2  Yes, compared with No or Perhaps
* Input:   the data in memory from 010-Prepare-data.do
* Creates: stored estimates m1 to m4, s1, and s2
* =============================================================================

version 16

meologit response i.would_do i.behavior i.self_blame anger5 i.male || study_id:
estimates store m1

* The effect of would_do now varies over people. Without this, the standard
* error of the gender difference in m3 would be too small.
meologit response i.would_do i.behavior i.self_blame anger5 i.male ///
    || study_id: would_do, covariance(unstructured)
estimates store m2

meologit response i.would_do##i.male i.behavior i.self_blame anger5 ///
    || study_id: would_do, covariance(unstructured)
estimates store m3

* would_do itself is left out, because the item terms already include it.
generate byte would_do_male = would_do * male
meologit response i.item_number i.male would_do_male anger5 ///
    || study_id: would_do, covariance(unstructured)
estimates store m4

generate byte perhaps_or_yes = response >= 1
generate byte yes = response == 2
melogit perhaps_or_yes i.would_do##i.male i.behavior i.self_blame anger5 ///
    || study_id: would_do, covariance(unstructured)
estimates store s1
melogit yes i.would_do##i.male i.behavior i.self_blame anger5 ///
    || study_id: would_do, covariance(unstructured)
estimates store s2
