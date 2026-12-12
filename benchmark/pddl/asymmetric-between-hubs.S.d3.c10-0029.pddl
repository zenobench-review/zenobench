(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 6)
         (= (citythreat city2) 0)
         (= (citythreat city3) 4)
         (= (citythreat city4) 3)
         (= (citythreat city5) 9)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 1988)
         (route city0 city1)
         (= (timeTerre city1 city0) 1988)
         (route city1 city0)
         (= (timeTerre city6 city1) 1426)
         (route city6 city1)
         (= (timeTerre city1 city6) 1426)
         (route city1 city6)
         (= (timeTerre city1 city2) 999)
         (route city1 city2)
         (= (timeTerre city1 city3) 1272)
         (route city1 city3)
         (= (timeTerre city1 city4) 1372)
         (route city1 city4)
         (= (timeTerre city1 city5) 2045)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 1822)
         (route city0 city2)
         (= (timeTerre city2 city0) 1822)
         (route city2 city0)
         (= (timeTerre city6 city2) 1206)
         (route city6 city2)
         (= (timeTerre city2 city6) 1206)
         (route city2 city6)
         (= (timeTerre city2 city1) 999)
         (route city2 city1)
         (= (timeTerre city2 city3) 497)
         (route city2 city3)
         (= (timeTerre city2 city4) 798)
         (route city2 city4)
         (= (timeTerre city2 city5) 1189)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 1402)
         (route city0 city3)
         (= (timeTerre city3 city0) 1402)
         (route city3 city0)
         (= (timeTerre city6 city3) 1695)
         (route city6 city3)
         (= (timeTerre city3 city6) 1695)
         (route city3 city6)
         (= (timeTerre city3 city1) 1272)
         (route city3 city1)
         (= (timeTerre city3 city2) 497)
         (route city3 city2)
         (= (timeTerre city3 city4) 335)
         (route city3 city4)
         (= (timeTerre city3 city5) 774)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 1068)
         (route city0 city4)
         (= (timeTerre city4 city0) 1068)
         (route city4 city0)
         (= (timeTerre city6 city4) 2004)
         (route city6 city4)
         (= (timeTerre city4 city6) 2004)
         (route city4 city6)
         (= (timeTerre city4 city1) 1372)
         (route city4 city1)
         (= (timeTerre city4 city2) 798)
         (route city4 city2)
         (= (timeTerre city4 city3) 335)
         (route city4 city3)
         (= (timeTerre city4 city5) 762)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 1476)
         (route city0 city5)
         (= (timeTerre city5 city0) 1476)
         (route city5 city0)
         (= (timeTerre city6 city5) 2264)
         (route city6 city5)
         (= (timeTerre city5 city6) 2264)
         (route city5 city6)
         (= (timeTerre city5 city1) 2045)
         (route city5 city1)
         (= (timeTerre city5 city2) 1189)
         (route city5 city2)
         (= (timeTerre city5 city3) 774)
         (route city5 city3)
         (= (timeTerre city5 city4) 762)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 1988 1822 1402 1068 1476 
; Durations (C_G side) : 
; 1426 1206 1695 2004 2264 
; Costs : 
; 6 0 4 3 9 
; Central flights : 
; 0 999 1272 1372 2045 
; 999 0 497 798 1189 
; 1272 497 0 335 774 
; 1372 798 335 0 762 
; 2045 1189 774 762 0 