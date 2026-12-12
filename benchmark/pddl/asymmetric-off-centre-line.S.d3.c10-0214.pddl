(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 5)
         (= (citythreat city3) 1)
         (= (citythreat city4) 2)
         (= (citythreat city5) 10)
         (= (citythreat city6) 0)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 3138)
         (route city0 city1)
         (= (timeTerre city1 city0) 3138)
         (route city1 city0)
         (= (timeTerre city7 city1) 3584)
         (route city7 city1)
         (= (timeTerre city1 city7) 3584)
         (route city1 city7)
         (= (timeTerre city1 city2) 174)
         (route city1 city2)
         (= (timeTerre city1 city3) 3806)
         (route city1 city3)
         (= (timeTerre city1 city4) 787)
         (route city1 city4)
         (= (timeTerre city1 city5) 88)
         (route city1 city5)
         (= (timeTerre city1 city6) 2609)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 2973)
         (route city0 city2)
         (= (timeTerre city2 city0) 2973)
         (route city2 city0)
         (= (timeTerre city7 city2) 3441)
         (route city7 city2)
         (= (timeTerre city2 city7) 3441)
         (route city2 city7)
         (= (timeTerre city2 city1) 174)
         (route city2 city1)
         (= (timeTerre city2 city3) 3632)
         (route city2 city3)
         (= (timeTerre city2 city4) 613)
         (route city2 city4)
         (= (timeTerre city2 city5) 262)
         (route city2 city5)
         (= (timeTerre city2 city6) 2435)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 1301)
         (route city0 city3)
         (= (timeTerre city3 city0) 1301)
         (route city3 city0)
         (= (timeTerre city7 city3) 2166)
         (route city7 city3)
         (= (timeTerre city3 city7) 2166)
         (route city3 city7)
         (= (timeTerre city3 city1) 3806)
         (route city3 city1)
         (= (timeTerre city3 city2) 3632)
         (route city3 city2)
         (= (timeTerre city3 city4) 3019)
         (route city3 city4)
         (= (timeTerre city3 city5) 3894)
         (route city3 city5)
         (= (timeTerre city3 city6) 1197)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 2405)
         (route city0 city4)
         (= (timeTerre city4 city0) 2405)
         (route city4 city0)
         (= (timeTerre city7 city4) 2964)
         (route city7 city4)
         (= (timeTerre city4 city7) 2964)
         (route city4 city7)
         (= (timeTerre city4 city1) 787)
         (route city4 city1)
         (= (timeTerre city4 city2) 613)
         (route city4 city2)
         (= (timeTerre city4 city3) 3019)
         (route city4 city3)
         (= (timeTerre city4 city5) 875)
         (route city4 city5)
         (= (timeTerre city4 city6) 1822)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 3221)
         (route city0 city5)
         (= (timeTerre city5 city0) 3221)
         (route city5 city0)
         (= (timeTerre city7 city5) 3657)
         (route city7 city5)
         (= (timeTerre city5 city7) 3657)
         (route city5 city7)
         (= (timeTerre city5 city1) 88)
         (route city5 city1)
         (= (timeTerre city5 city2) 262)
         (route city5 city2)
         (= (timeTerre city5 city3) 3894)
         (route city5 city3)
         (= (timeTerre city5 city4) 875)
         (route city5 city4)
         (= (timeTerre city5 city6) 2697)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 1065)
         (route city0 city6)
         (= (timeTerre city6 city0) 1065)
         (route city6 city0)
         (= (timeTerre city7 city6) 2033)
         (route city7 city6)
         (= (timeTerre city6 city7) 2033)
         (route city6 city7)
         (= (timeTerre city6 city1) 2609)
         (route city6 city1)
         (= (timeTerre city6 city2) 2435)
         (route city6 city2)
         (= (timeTerre city6 city3) 1197)
         (route city6 city3)
         (= (timeTerre city6 city4) 1822)
         (route city6 city4)
         (= (timeTerre city6 city5) 2697)
         (route city6 city5)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city7)
         (at person2 city7)
         (at person3 city7)
         (at person4 city7)
         (at plane1 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 3138 2973 1301 2405 3221 1065 
; Durations (C_G side) : 
; 3584 3441 2166 2964 3657 2033 
; Costs : 
; 7 5 1 2 10 0 
; Central flights : 
; 0 174 3806 787 88 2609 
; 174 0 3632 613 262 2435 
; 3806 3632 0 3019 3894 1197 
; 787 613 3019 0 875 1822 
; 88 262 3894 875 0 2697 
; 2609 2435 1197 1822 2697 0 